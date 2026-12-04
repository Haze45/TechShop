import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

const GEMINI_MODEL = "gemini-embedding-001";
const EMBEDDING_DIMENSIONS = 1536;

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
    if (req.method !== "POST") {
      return jsonResponse({ error: "Method not allowed" }, 405);
    }

    // Validate the user's access token.
    const authorization = req.headers.get("Authorization");

    if (!authorization?.startsWith("Bearer ")) {
      return jsonResponse({ error: "Missing access token" }, 401);
    }

    const accessToken = authorization.replace("Bearer ", "");

    const supabaseUrl = Deno.env.get("SUPABASE_URL");
    const supabaseAnonKey = Deno.env.get("SUPABASE_ANON_KEY");
    const geminiApiKey = Deno.env.get("GEMINI_API_KEY");

    if (!supabaseUrl || !supabaseAnonKey || !geminiApiKey) {
      return jsonResponse(
        { error: "Required environment variables are missing" },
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
      return jsonResponse({ error: "Invalid or expired access token" }, 401);
    }

    // Validate request body.
    const body = await req.json();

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

    const matchCount = Math.min(
      Math.max(Number(body.match_count) || 20, 1),
      100,
    );

    const matchThreshold = Number.isFinite(Number(body.match_threshold))
      ? Math.min(Math.max(Number(body.match_threshold), 0), 1)
      : 0.30;

    // Generate the query embedding using Gemini.
    const geminiResponse = await fetch(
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

    if (!geminiResponse.ok) {
      const errorText = await geminiResponse.text();

      console.error("Gemini embedding error:", errorText);

      return jsonResponse(
        { error: "Failed to generate search embedding" },
        502,
      );
    }

    const geminiData = await geminiResponse.json();
    const values = geminiData.embedding?.values;

    if (
      !Array.isArray(values) ||
      values.length !== EMBEDDING_DIMENSIONS ||
      !values.every((value: unknown) => typeof value === "number")
    ) {
      return jsonResponse(
        { error: "Gemini returned an invalid embedding" },
        502,
      );
    }

    // Convert the embedding into pgvector's string representation.
    const queryEmbedding = `[${values.join(",")}]`;

    // Find semantically similar products.
    const { data: results, error: searchError } = await supabase.rpc(
      "search_products_semantic",
      {
        query_embedding: queryEmbedding,
        match_count: matchCount,
        match_threshold: matchThreshold,
      },
    );

    if (searchError) {
      console.error("Semantic search RPC error:", searchError);

      return jsonResponse(
        { error: "Failed to search products" },
        500,
      );
    }

    return jsonResponse({
      success: true,
      query,
      count: results?.length ?? 0,
      results: results ?? [],
    });
  } catch (error) {
    console.error("Semantic search error:", error);

    return jsonResponse(
      { error: "An unexpected error occurred" },
      500,
    );
  }
});