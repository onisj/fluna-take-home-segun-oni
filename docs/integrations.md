# Integrations — Company Mention Monitor

**Created:** 2026-03-03
**Phase:** Layout

## Service Dependencies

| Service | Purpose | Auth | Rate Limits | Cost |
|---------|---------|------|-------------|------|
| Supabase PostgreSQL | Record storage, caching, realtime | Service role key (auto-injected) | N/A | Free tier |
| Supabase Edge Functions | Entry point, validation, dedup | Anon key (or JWT) | N/A | Free tier |
| n8n (local) | Workflow orchestration | None (webhook URL) | N/A | Free (open source) |
| Gemini 2.0 Flash API | AI search with web grounding | API key (query param) | 15 RPM free tier | Free |
| Google Search (via Gemini) | Real-time web results | Bundled with Gemini grounding | Bundled | Free |

## Data Flow

```
1. Client POSTs { companyName, requestor }
       │
       ▼
2. Edge Function (Deno)
   ├── Validates input (400 if invalid)
   ├── Checks Supabase for cached result (200 if found)
   ├── Checks for running request (202 if found)
   ├── INSERTs record with status: Running
   ├── Fires n8n webhook (fire-and-forget)
   └── Returns 202 + record ID
       │
       ▼
3. n8n Workflow (7 nodes)
   ├── Webhook receives payload
   ├── Prepares Gemini prompt (climate/cleantech focus)
   ├── Calls Gemini 2.0 Flash with google_search grounding
   ├── Parses response, calculates quality score
   ├── IF success → PATCHes record to Completed
   └── IF failure → PATCHes record to Failed
       │
       ▼
4. Supabase PostgreSQL
   └── Record updated, client polls or uses Realtime
```

## Credential Flow

```
Environment (Supabase runtime)
├── SUPABASE_URL           → passed to n8n in webhook payload
├── SUPABASE_SERVICE_ROLE_KEY → passed to n8n in webhook payload
├── GEMINI_API_KEY         → passed to n8n in webhook payload
└── N8N_WEBHOOK_URL        → used by Edge Function to fire webhook
```

n8n has no persisted secrets — all credentials arrive via the webhook body.

## n8n Workflow Design (7 nodes)

```
Webhook
  → Prepare Gemini Request (Code)
  → Search with Gemini AI (HTTP Request, continueOnFail)
  → Parse Response & Calculate Quality (Code, try/catch)
  → Processing Succeeded? (IF on success flag)
      ├── true  → Update Record → Completed (PATCH to Supabase REST)
      └── false → Update Record → Failed (PATCH to Supabase REST)
```

### Node Details

| # | Node | Type | Key Config |
|---|------|------|-----------|
| 1 | Webhook | webhook | path: `company-mention-monitor`, responseMode: `onReceived` |
| 2 | Prepare Gemini Request | code | Builds prompt + Gemini API request body |
| 3 | Search with Gemini AI | httpRequest | POST to Gemini v1beta, `continueOnFail: true`, 60s timeout |
| 4 | Parse Response & Calculate Quality | code | JSON parse, validation, quality scoring, try/catch |
| 5 | Processing Succeeded? | if | Routes on `$json.success === true` |
| 6 | Update Record → Completed | httpRequest | PATCH to Supabase REST with mentions_output + quality |
| 7 | Update Record → Failed | httpRequest | PATCH to Supabase REST with error_message |

### Gemini API Config

- Model: `gemini-2.0-flash`
- Endpoint: `v1beta/models/gemini-2.0-flash:generateContent`
- Tools: `[{ google_search: {} }]` (grounding)
- Temperature: `0.2` (low hallucination)
- Prompt: structured to request JSON matching `mentions_output` schema

## Timing

| Step | Duration |
|------|----------|
| Edge Function (validate + dedup + insert + fire) | < 200ms |
| Gemini API with grounding | 3-10s |
| Parse + quality scoring | < 50ms |
| Supabase PATCH | < 100ms |
| **Total end-to-end** | **5-15s** |
