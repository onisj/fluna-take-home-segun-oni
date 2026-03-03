// ============================================================================
// Submit Company Mention — Supabase Edge Function
//
// Implements: docs/api-contract.md
// Phase: eXecute (ELIXIRS Phase 4), Step 2
//
// Thin proxy: validate input → dedup check → create record → fire n8n → return.
// ============================================================================

import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

// ── Constants ─────────────────────────────────────────────────────────────────

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
};

// Bonus 1: Cache window for duplicate detection
const CACHE_WINDOW_HOURS = 24;

// ── Main Handler ──────────────────────────────────────────────────────────────

Deno.serve(async (req) => {
  // CORS preflight
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  if (req.method !== "POST") {
    return jsonResponse(
      { error: "Method not allowed. Use POST." },
      405,
    );
  }

  try {
    // ── Validate input (per api-contract.md) ──────────────────────────────

    const body = await req.json();
    const { companyName, requestor } = body;

    if (!companyName || typeof companyName !== "string") {
      return jsonResponse(
        { error: "companyName is required and must be a string." },
        400,
      );
    }

    if (!requestor || typeof requestor !== "string") {
      return jsonResponse(
        { error: "requestor is required and must be a string." },
        400,
      );
    }

    // ── Initialize Supabase client ────────────────────────────────────────

    const supabaseUrl = Deno.env.get("SUPABASE_URL")!;
    const supabaseServiceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
    const n8nWebhookUrl = Deno.env.get("N8N_WEBHOOK_URL")!;
    const geminiApiKey = Deno.env.get("GEMINI_API_KEY")!;

    const supabase = createClient(supabaseUrl, supabaseServiceKey);

    const normalizedName = companyName.trim();

    // ── Bonus 1: Duplicate detection (per api-contract.md) ────────────────
    //
    // 1. Completed result within 24h → return cached (200)
    // 2. Running request exists → return its ID (202)
    // 3. Otherwise → start new search (202)

    const cacheThreshold = new Date(
      Date.now() - CACHE_WINDOW_HOURS * 60 * 60 * 1000,
    ).toISOString();

    // Check for cached completed result
    const { data: cachedResult } = await supabase
      .from("company_mentions")
      .select("*")
      .eq("company_name", normalizedName)
      .eq("status", "Completed")
      .gte("updated_at", cacheThreshold)
      .order("updated_at", { ascending: false })
      .limit(1)
      .maybeSingle();

    if (cachedResult) {
      return jsonResponse({
        id: cachedResult.id,
        status: "Completed",
        cached: true,
        message: `Recent result available (updated ${cachedResult.updated_at}). Returning cached data.`,
        data: cachedResult,
      }, 200);
    }

    // Check for already-running request
    const { data: runningRequest } = await supabase
      .from("company_mentions")
      .select("id, status, created_at")
      .eq("company_name", normalizedName)
      .eq("status", "Running")
      .order("created_at", { ascending: false })
      .limit(1)
      .maybeSingle();

    if (runningRequest) {
      return jsonResponse({
        id: runningRequest.id,
        status: "Running",
        message:
          "A search for this company is already in progress. Poll this record for results.",
      }, 202);
    }

    // ── Create new record (status: Running) ───────────────────────────────

    const { data: record, error: insertError } = await supabase
      .from("company_mentions")
      .insert({
        company_name: normalizedName,
        requestor: requestor.trim(),
        status: "Running",
      })
      .select()
      .single();

    if (insertError || !record) {
      console.error("Failed to create record:", insertError);
      return jsonResponse(
        {
          error: "Failed to create record.",
          details: insertError?.message,
        },
        500,
      );
    }

    // ── Fire n8n webhook (non-blocking) ───────────────────────────────────
    // Per integrations.md: fire-and-forget pattern

    const webhookPayload = {
      recordId: record.id,
      companyName: normalizedName,
      requestor: requestor.trim(),
      supabaseUrl,
      supabaseServiceKey,
      geminiApiKey,
    };

    fetch(n8nWebhookUrl, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify(webhookPayload),
    }).catch(async (err) => {
      // Per edge-cases.md: if webhook fails, mark record as Failed
      console.error("Failed to trigger n8n webhook:", err);
      await supabase
        .from("company_mentions")
        .update({
          status: "Failed",
          error_message: `Failed to trigger processing workflow: ${err.message}`,
        })
        .eq("id", record.id);
    });

    // ── Return immediately (202 Accepted) ─────────────────────────────────

    return jsonResponse(
      {
        id: record.id,
        status: "Running",
        message:
          "Company mention search initiated. Poll this record for results.",
      },
      202,
    );
  } catch (err) {
    console.error("Unhandled error:", err);
    return jsonResponse(
      { error: "Internal server error.", details: (err as Error).message },
      500,
    );
  }
});

// ── Helpers ───────────────────────────────────────────────────────────────────

function jsonResponse(data: Record<string, unknown>, status = 200): Response {
  return new Response(JSON.stringify(data), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}
