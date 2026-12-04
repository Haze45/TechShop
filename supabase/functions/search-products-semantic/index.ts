
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

const GEMINI_MODEL = "gemini-embedding-001";
const EMBEDDING_DIMENSIONS = 1536;
const RRF_CONSTANT = 60;

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  const jsonResponse = (data: unknown, status = 200) =>
    new Response(JSON.stringify(data), {
      status,
      headers: {
        ...corsHeaders,
        "Content-Type": "application/json",
      },
    });

  try {
    // 1. Validate HTTP method.
    if (req.method !== "POST") {
      return jsonResponse({ error: "Method not allowed" }, 405);
    }

    // 2. Validate access token.
    const authorization = req.headers.get("Authorization");

    if (!authorization?.startsWith("Bearer ")) {
      return jsonResponse({ error: "Missing access token" }, 401);
    }

    const accessToken = authorization.replace("Bearer ", "");

    const supabaseUrl = Deno.env.get("SUPABASE_URL");
    const supabaseAnonKey = Deno.env.get("SUPABASE_ANON_KEY");
    const geminiApiKey = Deno.env.get("GEMINI_API_KEY");

    // Supabase credentials are required even for fuzzy fallback.
    if (!supabaseUrl || !supabaseAnonKey) {
      return jsonResponse(
        { error: "Supabase environment variables are missing" },
        500,
      );
    }

    const supabase = createClient(supabaseUrl, supabaseAnonKey, {
      global: {
        headers: {
          Authorization: `Bearer ${accessToken}`,
        },
      },
    });

    const { data: authData, error: authError } =
      await supabase.auth.getUser(accessToken);

    if (authError || !authData.user) {
      return jsonResponse(
        { error: "Invalid or expired access token" },
        401,
      );
    }

    // 3. Validate request body.
    const body = await req.json();

    if (!body || typeof body !== "object" || Array.isArray(body)) {
      return jsonResponse({ error: "Invalid request body" }, 400);
    }

    const query = typeof body.query === "string"
      ? body.query.trim()
      : "";

    if (!query) {
      return jsonResponse({ error: "Search query is required" }, 400);
    }

    if (query.length > 200) {
      return jsonResponse(
        { error: "Search query must not exceed 200 characters" },
        400,
      );
    }

    const requestedCount = Number(body.match_count);
    const matchCount = Number.isFinite(requestedCount)
      ? Math.min(Math.max(Math.floor(requestedCount), 1), 100)
      : 20;

    const requestedThreshold = Number(body.match_threshold);
    const matchThreshold = Number.isFinite(requestedThreshold)
      ? Math.min(Math.max(requestedThreshold, 0), 1)
      : 0.30;

    // 4. Fuzzy-only fallback.
    const runFuzzyFallback = async (reason: string) => {
      console.warn("Using fuzzy-only fallback:", reason);

      const { data, error } = await supabase.rpc(
        "search_products_paginated",
        {
          p_query: query,
          p_page: 0,
          p_limit: matchCount,
          p_sort_option: "newest",
        },
      );

      if (error) {
        console.error("Fuzzy fallback error:", error);

        return jsonResponse(
          { error: "Fuzzy fallback search failed" },
          500,
        );
      }

      const results = (data ?? []).map(
        (product: { id: string }, index: number) => ({
          product_id: product.id,
          hybrid_score: 1 / (RRF_CONSTANT + index + 1),
          similarity: null,
          sources: ["fuzzy"],
        }),
      );

      return jsonResponse({
        success: true,
        query,
        search_type: "fuzzy_fallback",
        fallback_reason: reason,
        count: results.length,
        results,
      });
    };

    // 5. Check Gemini API key.
    if (!geminiApiKey) {
      return await runFuzzyFallback("Gemini API key is not configured");
    }

    // 6. Generate Gemini query embedding.
    let geminiResponse: Response;

    try {
      geminiResponse = await fetch(
        `https://generativelanguage.googleapis.com/v1beta/models/${GEMINI_MODEL}:embedContent`,
        {
          method: "POST",
          headers: {
            "Content-Type": "application/json",
            "x-goog-api-key": geminiApiKey,
          },
          body: JSON.stringify({
            model: `models/${GEMINI_MODEL}`,
            content: {
              parts: [{ text: query }],
            },
            taskType: "RETRIEVAL_QUERY",
            outputDimensionality: EMBEDDING_DIMENSIONS,
          }),
        },
      );
    } catch (error) {
      console.error("Gemini network error:", error);

      return await runFuzzyFallback("Gemini API request failed");
    }

    if (!geminiResponse.ok) {
      const errorText = await geminiResponse.text();
      console.error("Gemini embedding error:", errorText);

      return await runFuzzyFallback("Gemini API unavailable");
    }

    const geminiData = await geminiResponse.json();
    const values = geminiData.embedding?.values;

    if (
      !Array.isArray(values) ||
      values.length !== EMBEDDING_DIMENSIONS ||
      !values.every(
        (value: unknown) =>
          typeof value === "number" && Number.isFinite(value),
      )
    ) {
      return await runFuzzyFallback("Invalid Gemini embedding");
    }

    const queryEmbedding = `[${values.join(",")}]`;

    // 7. Run fuzzy and semantic searches in parallel.
    const [fuzzyResponse, semanticResponse] = await Promise.all([
      supabase.rpc("search_products_paginated", {
        p_query: query,
        p_page: 0,
        p_limit: matchCount,
        p_sort_option: "newest",
      }),

      supabase.rpc("search_products_semantic", {
        query_embedding: queryEmbedding,
        match_count: matchCount,
        match_threshold: matchThreshold,
      }),
    ]);

    if (fuzzyResponse.error) {
      console.error("Fuzzy search RPC error:", fuzzyResponse.error);

      return jsonResponse(
        { error: "Fuzzy search failed" },
        500,
      );
    }

    if (semanticResponse.error) {
      console.error(
        "Semantic search RPC error:",
        semanticResponse.error,
      );

      return await runFuzzyFallback("Semantic database search failed");
    }

    // 8. Combine rankings using Reciprocal Rank Fusion.
    const hybridScores = new Map<
      string,
      {
        product_id: string;
        hybrid_score: number;
        similarity: number | null;
        sources: string[];
      }
    >();

    // Add fuzzy results.
    (fuzzyResponse.data ?? []).forEach(
      (product: { id: string }, index: number) => {
        const id = product.id;

        if (!id) return;

        const score = 1 / (RRF_CONSTANT + index + 1);

        hybridScores.set(id, {
          product_id: id,
          hybrid_score: score,
          similarity: null,
          sources: ["fuzzy"],
        });
      },
    );

    // Add semantic results.
    (semanticResponse.data ?? []).forEach(
      (
        result: {
          product_id: string;
          similarity: number;
        },
        index: number,
      ) => {
        const id = result.product_id;

        if (!id) return;

        const score = 1 / (RRF_CONSTANT + index + 1);
        const existing = hybridScores.get(id);

        if (existing) {
          existing.hybrid_score += score;
          existing.similarity = result.similarity;
          existing.sources.push("semantic");
        } else {
          hybridScores.set(id, {
            product_id: id,
            hybrid_score: score,
            similarity: result.similarity,
            sources: ["semantic"],
          });
        }
      },
    );

    // 9. Sort combined results.
    const results = Array.from(hybridScores.values())
      .sort((a, b) => b.hybrid_score - a.hybrid_score)
      .slice(0, matchCount);

    return jsonResponse({
      success: true,
      query,
      search_type: "hybrid",
      count: results.length,
      results,
    });
  } catch (error) {
    console.error("Hybrid search error:", error);

    return jsonResponse(
      { error: "An unexpected error occurred" },
      500,
    );
  }
});
