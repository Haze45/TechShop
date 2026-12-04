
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

const PAGE_SIZE_MAX = 20;
const MAX_CANDIDATES = 100;
const MAX_PAGE = 4;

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
    let body: Record<string, unknown>;

    try {
      const parsedBody = await req.json();

      if (
        !parsedBody ||
        typeof parsedBody !== "object" ||
        Array.isArray(parsedBody)
      ) {
        return jsonResponse({ error: "Invalid request body" }, 400);
      }

      body = parsedBody as Record<string, unknown>;
    } catch {
      return jsonResponse({ error: "Invalid JSON request body" }, 400);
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

    // 4. Validate pagination.
    const requestedPage = Number(body.page);
    const page = Number.isFinite(requestedPage)
      ? Math.max(Math.floor(requestedPage), 0)
      : 0;

    const requestedPageSize = Number(body.page_size);
    const pageSize = Number.isFinite(requestedPageSize)
      ? Math.min(
        Math.max(Math.floor(requestedPageSize), 1),
        PAGE_SIZE_MAX,
      )
      : PAGE_SIZE_MAX;

    // Hybrid candidate retrieval is capped at 100 results.
    if (page > MAX_PAGE) {
      return jsonResponse(
        {
          error: "Maximum hybrid search page reached",
          max_page: MAX_PAGE,
          max_page_size: PAGE_SIZE_MAX,
        },
        400,
      );
    }

    // Fetch one extra candidate to determine whether another page exists.
    const candidateCount = Math.min(
      (page + 1) * pageSize + 1,
      MAX_CANDIDATES,
    );

    const requestedThreshold = Number(body.match_threshold);
    const matchThreshold = Number.isFinite(requestedThreshold)
      ? Math.min(Math.max(requestedThreshold, 0), 1)
      : 0.30;

    // 5. Fuzzy-only fallback.
    const runFuzzyFallback = async (reason: string) => {
      console.warn("Using fuzzy-only fallback:", reason);

      const { data, error } = await supabase.rpc(
        "search_products_paginated",
        {
          p_query: query,
          p_page: page,
          p_limit: pageSize,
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

      const products = data ?? [];

      const results = products.map(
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
        page,
        page_size: pageSize,
        count: results.length,
        has_more: results.length === pageSize,
        pagination_limited: false,
        results,
      });
    };

    // 6. Check Gemini API key.
    if (!geminiApiKey) {
      return await runFuzzyFallback(
        "Gemini API key is not configured",
      );
    }

    // 7. Generate Gemini query embedding.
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

    let geminiData: {
      embedding?: {
        values?: unknown[];
      };
    };

    try {
      geminiData = await geminiResponse.json();
    } catch (error) {
      console.error("Gemini JSON parsing error:", error);

      return await runFuzzyFallback(
        "Gemini returned an invalid response",
      );
    }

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

    // 8. Run fuzzy and semantic searches in parallel.
    const [fuzzyResponse, semanticResponse] = await Promise.all([
      supabase.rpc("search_products_paginated", {
        p_query: query,
        p_page: 0,
        p_limit: candidateCount,
        p_sort_option: "newest",
      }),

      supabase.rpc("search_products_semantic", {
        query_embedding: queryEmbedding,
        match_count: candidateCount,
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

      return await runFuzzyFallback(
        "Semantic database search failed",
      );
    }

    // 9. Combine rankings using Reciprocal Rank Fusion.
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

    // 10. Sort combined results and extract requested page.
    const sortedResults = Array.from(hybridScores.values())
      .sort((a, b) => b.hybrid_score - a.hybrid_score);

    const startIndex = page * pageSize;
    const endIndex = startIndex + pageSize;

    const results = sortedResults.slice(startIndex, endIndex);

    const hasMore = sortedResults.length > endIndex;
    const paginationLimited = candidateCount >= MAX_CANDIDATES;

    return jsonResponse({
      success: true,
      query,
      search_type: "hybrid",
      page,
      page_size: pageSize,
      count: results.length,
      has_more: hasMore,
      pagination_limited: paginationLimited,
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
