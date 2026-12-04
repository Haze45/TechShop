
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

const BATCH_SIZE = 10;
const EMBEDDING_DIMENSIONS = 1536;

Deno.serve(async (req: Request) => {
  const jsonResponse = (
    body: Record<string, unknown>,
    status = 200,
  ) =>
    new Response(JSON.stringify(body), {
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
    if (req.method !== "POST") {
      return jsonResponse({ error: "Method not allowed" }, 405);
    }

    const authorization = req.headers.get("Authorization");

    if (!authorization?.startsWith("Bearer ")) {
      return jsonResponse({ error: "Authentication required" }, 401);
    }

    const supabaseUrl = Deno.env.get("SUPABASE_URL")!;
    const anonKey = Deno.env.get("SUPABASE_ANON_KEY")!;
    const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
    const geminiApiKey = Deno.env.get("GEMINI_API_KEY");

    if (!geminiApiKey) {
      return jsonResponse(
        { error: "GEMINI_API_KEY is not configured" },
        500,
      );
    }

    // Authenticate the caller.
    const userClient = createClient(supabaseUrl, anonKey, {
      global: {
        headers: { Authorization: authorization },
      },
    });

    const {
      data: { user },
      error: userError,
    } = await userClient.auth.getUser();

    if (userError || !user) {
      return jsonResponse({ error: "Invalid authentication" }, 401);
    }

    // Only administrators can generate catalog embeddings.
    const { data: isAdmin, error: adminError } =
      await userClient.rpc("is_admin");

    if (adminError || isAdmin !== true) {
      return jsonResponse({ error: "Admin access required" }, 403);
    }

    const body = await req.json().catch(() => ({}));
    const afterId = body.after_id ?? null;

    // Validate optional pagination cursor.
    if (
      afterId !== null &&
      (
        typeof afterId !== "string" ||
        !/^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i
          .test(afterId)
      )
    ) {
      return jsonResponse({ error: "Invalid after_id" }, 400);
    }

    const adminClient = createClient(
      supabaseUrl,
      serviceRoleKey,
    );

    // Fetch products that do not yet have embeddings.
    let query = adminClient
      .from("products")
      .select("id, name, description, sku, specifications")
      .is("embedding", null)
      .order("id", { ascending: true })
      .limit(BATCH_SIZE);

    if (afterId) {
      query = query.gt("id", afterId);
    }

    const { data: products, error: fetchError } = await query;

    if (fetchError) {
      console.error("Product fetch error:", fetchError);

      return jsonResponse(
        { error: "Could not fetch products" },
        500,
      );
    }

    if (!products || products.length === 0) {
      const { count } = await adminClient
        .from("products")
        .select("id", { count: "exact", head: true })
        .is("embedding", null);

      return jsonResponse({
        success: true,
        processed: 0,
        failed: 0,
        remaining: count ?? 0,
        next_cursor: null,
        message: "No more products in this batch.",
      });
    }

    let processed = 0;
    const failures: Array<{
      product_id: string;
      error: string;
    }> = [];

    for (const product of products) {
      try {
        const productText = [
          `Product name: ${product.name ?? ""}`,
          `SKU: ${product.sku ?? ""}`,
          `Description: ${product.description ?? ""}`,
          `Specifications: ${
            JSON.stringify(product.specifications ?? {})
          }`,
        ].join("\n").slice(0, 6000);

        const response = await fetch(
          "https://generativelanguage.googleapis.com/v1beta/models/gemini-embedding-001:embedContent",
          {
            method: "POST",
            headers: {
              "Content-Type": "application/json",
              "x-goog-api-key": geminiApiKey,
            },
            body: JSON.stringify({
              model: "models/gemini-embedding-001",
              content: {
                parts: [{ text: productText }],
              },
              taskType: "RETRIEVAL_DOCUMENT",
              outputDimensionality: EMBEDDING_DIMENSIONS,
            }),
          },
        );

        if (!response.ok) {
          const errorText = await response.text();

          console.error(
            `Gemini error for ${product.id}:`,
            errorText,
          );

          failures.push({
            product_id: product.id,
            error: `Gemini API returned HTTP ${response.status}`,
          });

          continue;
        }

        const result = await response.json();
        const values = result?.embedding?.values;

        if (
          !Array.isArray(values) ||
          values.length !== EMBEDDING_DIMENSIONS ||
          !values.every(
            (value: unknown) =>
              typeof value === "number" && Number.isFinite(value),
          )
        ) {
          failures.push({
            product_id: product.id,
            error: "Invalid embedding dimensions or values",
          });

          continue;
        }

        const vector = `[${values.join(",")}]`;

        const { error: updateError } = await adminClient
          .from("products")
          .update({ embedding: vector })
          .eq("id", product.id)
          .is("embedding", null);

        if (updateError) {
          console.error(
            `Database update error for ${product.id}:`,
            updateError,
          );

          failures.push({
            product_id: product.id,
            error: "Could not save embedding",
          });

          continue;
        }

        processed++;

        // Small pause between Gemini requests.
        await new Promise((resolve) => setTimeout(resolve, 300));
      } catch (error) {
        console.error(
          `Processing error for ${product.id}:`,
          error,
        );

        failures.push({
          product_id: product.id,
          error: "Unexpected processing error",
        });
      }
    }

    const lastProductId = products[products.length - 1].id;

    // Continue with the next ID range if this batch was full.
    const nextCursor =
      products.length === BATCH_SIZE ? lastProductId : null;

    const { count: remaining } = await adminClient
      .from("products")
      .select("id", { count: "exact", head: true })
      .is("embedding", null);

    return jsonResponse({
      success: failures.length === 0,
      processed,
      failed: failures.length,
      failures,
      remaining: remaining ?? 0,
      next_cursor: nextCursor,
      message: "Batch processing completed.",
    });
  } catch (error) {
    console.error("Unexpected function error:", error);

    return jsonResponse(
      { error: "Internal server error" },
      500,
    );
  }
});
