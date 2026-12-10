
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

type RequestBody = Record<string, unknown>;

Deno.serve(async (req: Request) => {
  const jsonResponse = (data: unknown, status = 200) =>
    new Response(JSON.stringify(data), {
      status,
      headers: {
        ...corsHeaders,
        "Content-Type": "application/json",
      },
    });

  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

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
    let body: RequestBody;

    try {
      const parsedBody = await req.json();

      if (
        !parsedBody ||
        typeof parsedBody !== "object" ||
        Array.isArray(parsedBody)
      ) {
        return jsonResponse({ error: "Invalid request body" }, 400);
      }

      body = parsedBody as RequestBody;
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

    // 5. Validate optional category and brand IDs.
    const parseOptionalId = (
      value: unknown,
      fieldName: string,
    ): number | null => {
      if (value === null || value === undefined) {
        return null;
      }

      if (
        value === "" ||
        typeof value === "boolean" ||
        typeof value === "object"
      ) {
        throw new Error(
          `${fieldName} must be a positive integer or null`,
        );
      }

      const parsed = Number(value);

      if (!Number.isSafeInteger(parsed) || parsed <= 0) {
        throw new Error(
          `${fieldName} must be a positive integer or null`,
        );
      }

      return parsed;
    };

    let categoryId: number | null;
    let brandId: number | null;

    try {
      categoryId = parseOptionalId(body.category_id, "category_id");
      brandId = parseOptionalId(body.brand_id, "brand_id");
    } catch (error) {
      return jsonResponse(
        {
          error: error instanceof Error
            ? error.message
            : "Invalid filter parameters",
        },
        400,
      );
    }

    // 6. Validate price, stock and discount filters.
    const parseOptionalPrice = (
      value: unknown,
      fieldName: string,
    ): number | null => {
      if (value === null || value === undefined) return null;

      if (
        value === "" ||
        typeof value === "boolean" ||
        typeof value === "object"
      ) {
        throw new Error(
          `${fieldName} must be a non-negative number or null`,
        );
      }

      const parsed = Number(value);

      if (!Number.isFinite(parsed) || parsed < 0) {
        throw new Error(
          `${fieldName} must be a non-negative number or null`,
        );
      }

      return parsed;
    };

    const parseBoolean = (
      value: unknown,
      fieldName: string,
    ): boolean => {
      if (value === undefined || value === null) return false;

      if (typeof value !== "boolean") {
        throw new Error(`${fieldName} must be true or false`);
      }

      return value;
    };

    let minPrice: number | null;
    let maxPrice: number | null;
    let inStockOnly: boolean;
    let discountOnly: boolean;

    try {
      minPrice = parseOptionalPrice(body.min_price, "min_price");
      maxPrice = parseOptionalPrice(body.max_price, "max_price");

      inStockOnly = parseBoolean(body.in_stock_only, "in_stock_only");
      discountOnly = parseBoolean(body.discount_only, "discount_only");

      if (minPrice !== null && maxPrice !== null && minPrice > maxPrice) {
        throw new Error("Minimum price cannot exceed maximum price");
      }
    } catch (error) {
      return jsonResponse(
        {
          error: error instanceof Error
            ? error.message
            : "Invalid price or availability filters",
        },
        400,
      );
    }

    // Shared filter parameters for all database search calls.
    const filterParams = {
      p_category_id: categoryId,
      p_brand_id: brandId,
      p_min_price: minPrice,
      p_max_price: maxPrice,
      p_in_stock_only: inStockOnly,
      p_discount_only: discountOnly,
    };

    const activeFilters = {
      category_id: categoryId,
      brand_id: brandId,
      min_price: minPrice,
      max_price: maxPrice,
      in_stock_only: inStockOnly,
      discount_only: discountOnly,
    };

    // 7. Validate semantic similarity threshold.
    const requestedThreshold = Number(body.match_threshold);
    const matchThreshold = Number.isFinite(requestedThreshold)
      ? Math.min(Math.max(requestedThreshold, 0), 1)
      : 0.30;

    // Hybrid candidate retrieval is capped at 100 results.
    const candidateCount = Math.min(
      (page + 1) * pageSize + 1,
      MAX_CANDIDATES,
    );

    // 8. Fuzzy-only fallback.
    const runFuzzyFallback = async (reason: string) => {
      console.warn("Using fuzzy-only fallback:", reason);

      const { data, error } = await supabase.rpc(
        "search_products_filtered",
        {
          p_query: query,
          p_page: page,
          p_limit: pageSize,
          p_sort_option: "newest",
          ...filterParams,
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
        filters: activeFilters,
        results,
      });
    };

    // 9. Check Gemini API key.
    if (!geminiApiKey) {
      return await runFuzzyFallback(
        "Gemini API key is not configured",
      );
    }

    // 10. Generate Gemini query embedding.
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

      return await runFuzzyFallback(
        "Gemini API request failed",
      );
    }

    if (!geminiResponse.ok) {
      const errorText = await geminiResponse.text();
      console.error("Gemini embedding error:", errorText);

      return await runFuzzyFallback(
        "Gemini API unavailable",
      );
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
      return await runFuzzyFallback(
        "Invalid Gemini embedding",
      );
    }

    const queryEmbedding = `[${values.join(",")}]`;

    // 11. Run filtered fuzzy and semantic searches in parallel.
    const [fuzzyResponse, semanticResponse] = await Promise.all([
      supabase.rpc("search_products_filtered", {
        p_query: query,
        p_page: 0,
        p_limit: candidateCount,
        p_sort_option: "newest",
        ...filterParams,
      }),

      supabase.rpc("search_products_semantic_filtered", {
        query_embedding: queryEmbedding,
        match_count: candidateCount,
        match_threshold: matchThreshold,
        ...filterParams,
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

    // 12. Combine rankings using Reciprocal Rank Fusion.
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

    // 13. Sort combined results and extract requested page.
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
      filters: activeFilters,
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
