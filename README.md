# Fluna Take-Home: Company Mention Monitor

A feature that searches the web for recent climate tech / cleantech news about a given company, extracts structured information using Gemini AI with Google Search grounding, and stores the results in Supabase.

**Architecture:**

```
Frontend POST
  -> Supabase Edge Function (validates, deduplicates, creates record)
  -> n8n Workflow (Gemini AI search, parse, quality scoring)
  -> Supabase Database (stores results)
```

**Project Structure:**

```
fluna-take-home-segun-oni/
├── README.md
├── company-mention-monitor.json       <- n8n workflow (7 nodes)
├── migrations/
│   └── 001_create_company_mentions.sql
├── supabase/
│   └── functions/
│       └── submit-company-mention/
│           └── index.ts
├── docs/                              <- Specification documents
│   ├── app-brief.md                   <- Problem definition
│   ├── data-schema.md                 <- Database design
│   ├── api-contract.md                <- Endpoint definitions
│   ├── integrations.md                <- Service architecture
│   ├── tech-stack.md                  <- Technology choices
│   ├── edge-cases.md                  <- Failure modes
│   └── test-report.md                 <- Validation results
├── CLAUDE.md                          <- Project handbook
├── Makefile                           <- Phase tracking
├── .env.example
└── .gitignore
```

---

## Setup

### Prerequisites

- [Node.js](https://nodejs.org/) (v18+)
- [Supabase CLI](https://supabase.com/docs/guides/cli) -- `npm i -g supabase`
- A free [Supabase](https://supabase.com) project
- A free [Gemini API Key](https://aistudio.google.com)

### 1. Database Migration

Run the SQL migration against your Supabase project:

1. Open your Supabase dashboard -> **SQL Editor**
2. Paste the contents of `migrations/001_create_company_mentions.sql`
3. Click **Run**

This creates the `company_mentions` table with indexes, RLS policies, realtime, and the auto-updating `updated_at` trigger.

### 2. n8n Workflow

1. Start n8n locally:

   ```bash
   npx n8n
   ```

2. Open n8n at `http://localhost:5678`

3. Import the workflow:
   - Go to **Workflows** -> **Import from File**
   - Select `company-mention-monitor.json`

4. **Activate** the workflow (toggle in the top-right)

5. Note the webhook URL:

   ```
   http://localhost:5678/webhook/company-mention-monitor
   ```

### 3. Edge Function

1. Link your Supabase project:

   ```bash
   supabase link --project-ref <your-project-ref>
   ```

2. Set secrets:

   ```bash
   supabase secrets set \
     N8N_WEBHOOK_URL="http://localhost:5678/webhook/company-mention-monitor" \
     GEMINI_API_KEY="your-gemini-api-key"
   ```

   > **Note:** `SUPABASE_URL` and `SUPABASE_SERVICE_ROLE_KEY` are automatically available in Edge Functions.

3. Deploy the Edge Function:

   ```bash
   supabase functions deploy submit-company-mention --no-verify-jwt
   ```

   > `--no-verify-jwt` allows unauthenticated calls for testing. In production, remove this flag and pass a valid JWT.

### 4. Test End-to-End

```bash
curl -X POST \
  'https://<your-project-ref>.supabase.co/functions/v1/submit-company-mention' \
  -H 'Content-Type: application/json' \
  -H 'Authorization: Bearer <your-supabase-anon-key>' \
  -d '{
    "companyName": "Northvolt",
    "requestor": "analyst@fluna.co"
  }'
```

You should receive a `202` response immediately:

```json
{
  "id": "a1b2c3d4-...",
  "status": "Running",
  "message": "Company mention search initiated. Poll this record for results."
}
```

Then poll for the result:

```bash
curl 'https://<your-project-ref>.supabase.co/rest/v1/company_mentions?id=eq.<record-id>&select=*' \
  -H 'apikey: <your-supabase-anon-key>' \
  -H 'Authorization: Bearer <your-supabase-anon-key>'
```

Within ~10-15 seconds, the status should update to `Completed` with full `mentions_output`.

---

## n8n Workflow Canvas

> *(Add screenshot here after importing the workflow)*

The workflow has 7 nodes:

```
Webhook
  -> Prepare Gemini Request (Code)
  -> Search with Gemini AI (HTTP Request)
  -> Parse Response & Calculate Quality (Code)
  -> Processing Succeeded? (IF)
      |-- true  -> Update Record - Completed (HTTP Request -> Supabase)
      |-- false -> Update Record - Failed (HTTP Request -> Supabase)
```

---

## Design Decisions

### 1. Edge Function as Thin Proxy

Following Fluna's documented pattern, the Edge Function is intentionally minimal: validate input, create a record, trigger n8n, return immediately. All business logic (AI calls, parsing, scoring) lives in the n8n workflow. This keeps the Edge Function fast (<200ms response) and makes the workflow independently testable.

### 2. Gemini 2.5 Flash with Google Search Grounding

I chose `gemini-2.5-flash` because:

- It's fast and cost-effective
- Google Search grounding gives it access to real-time web data, which is essential for finding recent news
- The grounding metadata provides citations that validate the AI's claims

The prompt is carefully structured to request JSON output matching the exact schema from the spec. A low temperature (0.2) reduces hallucination.

### 3. Fire-and-Forget Pattern

The Edge Function triggers n8n without waiting for the response (`fetch()` without `await`). This ensures the caller gets an immediate `202 Accepted` regardless of how long the AI processing takes. The n8n workflow updates the database record asynchronously. The frontend can poll or use Supabase Realtime to detect completion.

### 4. Error Handling & Resilience

Instead of using n8n's error workflow (which requires a separate workflow), I use `continueOnFail: true` on the Gemini HTTP Request node. The Parse & Score code node wraps everything in try/catch and returns a `success: true/false` flag. The IF node routes to either the success or failure update path. This keeps all error handling visible in a single workflow.

Additional hardening measures in the workflow:

- **Gemini retry** — The Gemini HTTP node retries once after 5 seconds on failure (handles transient 429 rate-limit or 5xx errors from the free tier's 15 RPM limit)
- **PATCH fault tolerance** — Both Supabase update nodes (`Completed` and `Failed`) have `continueOnFail: true`, so a Supabase outage doesn't crash the workflow silently
- **Explicit Content-Type headers** — All HTTP request nodes set `Content-Type: application/json` explicitly rather than relying on n8n's auto-detection
- **Zero-mentions handling** — If Gemini returns valid JSON but finds no climate/cleantech coverage, the quality score is set to 50 (valid-but-empty) instead of 0, so it isn't mistaken for a failure

**Known tradeoff:** Credentials (Supabase service key, Gemini API key) are passed from the Edge Function to n8n via the webhook payload rather than stored as n8n credentials. This simplifies setup for reviewers (import the workflow and it works — no manual credential configuration in n8n), but means keys are visible in n8n execution logs. In production, these would be stored as n8n credentials or environment variables.

### 5. Quality Score as a Composite Metric

The quality score (0-100) measures four dimensions of result usefulness:

| Dimension | Weight | What It Measures |
|-----------|--------|------------------|
| Source Diversity | 0-25 | Are mentions from varied, independent sources? |
| Completeness | 0-25 | Are all data fields populated for each mention? |
| Recency | 0-25 | Are mentions from recent dates? |
| Relevance | 0-25 | What % of mentions are highly relevant to climate/cleantech? |

This gives analysts a quick signal about result reliability. A score of 80+ means diverse sources, complete data, recent coverage, and high relevance. A low score flags results that may need manual verification.

### 6. Spec-Driven Development

I followed a spec-driven approach: all design documents in `docs/` were written before any implementation code. The data schema spec drove the migration SQL, the API contract spec drove the Edge Function, and the integrations spec drove the n8n workflow. Each implementation was validated against its corresponding spec during the Inspect phase (see `docs/test-report.md`).

> **Note on `docs/` and `Makefile`:** These are not required deliverables — they are artifacts of the spec-driven process I used to build the project. Each spec was written before its corresponding implementation, and the Makefile tracked phase progression. They are included for transparency into my development process, not as part of the feature itself.

---

## Bonus Features

### Bonus 1: Handling Repeated Submissions

**Strategy: 24-hour cache with deduplication.**

When a company is submitted:

1. **If a "Completed" result exists within 24 hours** -> return it immediately (cached, no API call)
2. **If a "Running" request already exists** -> return its ID (prevents duplicate processing)
3. **Otherwise** -> start a new search

This prevents redundant Gemini API calls (saving quota), gives analysts instant results for recently-searched companies, and avoids race conditions from rapid duplicate submissions. The 24-hour window balances freshness (news changes daily) with efficiency.

### Bonus 2: Result Quality Metric

See "Quality Score as a Composite Metric" in Design Decisions above. The score and its breakdown are stored in `quality_score` (integer 0-100) and `quality_details` (JSONB) on every completed record.

### Bonus 3: What I Would Do Differently With More Time

**I would add a feedback loop that improves result quality over time.** Right now, the quality score is calculated heuristically -- it measures structural properties of the output (diversity, completeness, recency, relevance) but doesn't know whether the analyst actually found the results useful.

With more time, I'd add a simple thumbs-up/thumbs-down endpoint that analysts can hit after reviewing results. This feedback would be stored alongside the record and used to:

1. Weight the quality score dimensions based on what analysts actually care about (maybe recency matters more than source diversity for their use case)
2. Identify companies or topics where the AI consistently underperforms
3. Build a dataset for fine-tuning or prompt optimization

The technical implementation would be a new `feedback` column (JSONB) on the table, a small Edge Function endpoint (`POST /feedback`), and a periodic analysis job in n8n that adjusts prompt parameters based on aggregate feedback. This closes the loop between automated scoring and human judgment.
