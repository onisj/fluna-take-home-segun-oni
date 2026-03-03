# Data Schema — Company Mention Monitor

**Created:** 2026-03-03
**Phase:** Layout

## Tables

### `company_mentions`

One record per search request. Starts as `Running`, transitions to `Completed` or `Failed`.

| Column | Type | Nullable | Default | Purpose |
|--------|------|----------|---------|---------|
| `id` | UUID | No | `gen_random_uuid()` | Primary key |
| `company_name` | TEXT | No | — | Normalized company name (trimmed) |
| `requestor` | TEXT | No | — | Who submitted the request |
| `status` | TEXT | No | `'Running'` | `Running` / `Completed` / `Failed` |
| `mentions_output` | JSONB | Yes | — | Structured AI output (see below) |
| `error_message` | TEXT | Yes | — | Error details when status = `Failed` |
| `quality_score` | INTEGER | Yes | — | Composite quality metric 0-100 (Bonus 2) |
| `quality_details` | JSONB | Yes | — | Score breakdown by dimension |
| `created_at` | TIMESTAMPTZ | No | `NOW()` | When request was submitted |
| `updated_at` | TIMESTAMPTZ | No | `NOW()` | Auto-updated on every UPDATE |

### Status Lifecycle

```
Running  →  Completed   (AI succeeded, mentions_output populated)
Running  →  Failed      (AI errored, error_message populated)
```

### Check Constraint

`status IN ('Running', 'Completed', 'Failed')`

### `mentions_output` JSONB Shape

Matches the PDF spec's expected output exactly:

```json
{
  "companyName": "Northvolt",
  "searchDate": "March 2026",
  "totalMentionsFound": 3,
  "mentions": [
    {
      "headline": "...",
      "date": "November 2024",
      "source": "Reuters",
      "url": "https://...",
      "summary": "...",
      "sentiment": "positive | negative | neutral",
      "relevance": "high | medium | low"
    }
  ],
  "overallSentiment": "positive | negative | neutral",
  "keyThemes": ["theme1", "theme2"]
}
```

### `quality_details` JSONB Shape (Bonus 2)

```json
{
  "sourceDiversity": { "score": 20, "uniqueSources": 4, "totalMentions": 5 },
  "completeness": { "score": 25, "percent": 100 },
  "recency": { "score": 25, "percent": 100 },
  "relevance": { "score": 22, "percent": 80 }
}
```

## Indexes

| Index | Columns | Purpose |
|-------|---------|---------|
| `idx_company_mentions_company_status` | `(company_name, status, updated_at DESC)` | Duplicate detection — find recent completed/running results for a company |
| `idx_company_mentions_requestor` | `(requestor)` | Lookup by requestor |
| `idx_company_mentions_updated_at` | `(updated_at DESC)` | Time-based queries, cleanup |

## Triggers

| Trigger | Event | Action |
|---------|-------|--------|
| `on_company_mentions_update` | BEFORE UPDATE | Sets `updated_at = NOW()` |

## Row Level Security

| Policy | Scope | Rule |
|--------|-------|------|
| Service role full access | ALL | `USING (true) WITH CHECK (true)` |

## Realtime

Table added to `supabase_realtime` publication for frontend subscriptions.

## Relationships

None — single-table design. Sufficient for the assessment scope.

## Encrypted Fields

None — no PII stored (company names and email identifiers are not sensitive).
