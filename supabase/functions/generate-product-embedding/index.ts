
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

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
        { error: "Gemini API key is not configured" },
        500,
      );
    }

    // Verify the caller and check admin permissions.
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

    const { data: isAdmin, error: adminError } =
      await userClient.rpc("is_admin");

    if (adminError || isAdmin !== true) {
      return jsonResponse({ error: "Admin access required" }, 403);
    }

    const { product_id } = await req.json();

    if (
      typeof product_id !== "string" ||
      product_id.trim().length === 0
    ) {
      return jsonResponse({ error: "Valid product_id is required" }, 400);
    }

    // Service-role client is used only after admin authorization.
    const adminClient = createClient(
      supabaseUrl,
      serviceRoleKey,
    );

    const { data: product, error: productError } =
      await adminClient
        .from("products")
        .select("id, name, description, sku, specifications")
        .eq("id", product_id)
        .single();

    if (productError || !product) {
      return jsonResponse({ error: "Product not found" }, 404);
    }

    // Build a descriptive text document for this product.
    const productText = [
      `Product name: ${product.name ?? ""}`,
      `SKU: ${product.sku ?? ""}`,
      `Description: ${product.description ?? ""}`,
      `Specifications: ${
        JSON.stringify(product.specifications ?? {})
      }`,
    ].join("\n").slice(0, 12000);

    // Generate a 1536-dimensional document embedding.
    const geminiResponse = await fetch(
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
          outputDimensionality: 1536,
        }),
      },
    );

    if (!geminiResponse.ok) {
      const errorText = await geminiResponse.text();
      console.error("Gemini API error:", errorText);

      return jsonResponse(
        { error: "Gemini embedding generation failed" },
        502,
      );
    }

    const geminiData = await geminiResponse.json();
    const values = geminiData?.embedding?.values;

    if (!Array.isArray(values) || values.length !== 1536) {
      console.error("Unexpected embedding response dimensions");

      return jsonResponse(
        { error: "Invalid embedding returned by Gemini" },
        502,
      );
    }

    // Store the vector in Supabase.
    const vector = `[${values.join(",")}]`;

    const { error: updateError } = await adminClient
      .from("products")
      .update({ embedding: vector })
      .eq("id", product.id);

    if (updateError) {
      console.error("Embedding database update failed:", updateError);

      return jsonResponse(
        { error: "Could not save product embedding" },
        500,
      );
    }

    return jsonResponse({
      success: true,
      product_id: product.id,
      product_name: product.name,
      dimensions: values.length,
    });
  } catch (error) {
    console.error("Unexpected function error:", error);

    return jsonResponse(
      { error: "Internal server error" },
      500,
    );
  }
});
