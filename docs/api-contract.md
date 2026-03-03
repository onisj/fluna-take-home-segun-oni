# API Contract — Company Mention Monitor

**Created:** 2026-03-03
**Phase:** Layout

## Endpoints

### POST `/functions/v1/submit-company-mention`

Submit a company for climate tech mention search.

**Request Body:**

| Field | Type | Required | Validation |
|-------|------|----------|------------|
| `companyName` | string | Yes | Non-empty string |
| `requestor` | string | Yes | Non-empty string |

```json
{
  "companyName": "Northvolt",
  "requestor": "analyst@fluna.co"
}
```

**Response Scenarios:**

| Scenario | Status | When |
|----------|--------|------|
| New search started | `202 Accepted` | No recent result exists |
| Cached result | `200 OK` | Completed result within 24h (Bonus 1) |
| Already running | `202 Accepted` | Running request already exists (Bonus 1) |
| Bad input | `400 Bad Request` | Missing/invalid companyName or requestor |
| CORS preflight | `200 OK` | OPTIONS request |
| Server error | `500 Internal Server Error` | DB or webhook failure |

**202 Response (new search):**

```json
{
  "id": "a1b2c3d4-...",
  "status": "Running",
  "message": "Company mention search initiated. Poll this record for results."
}
```

**200 Response (cached — Bonus 1):**

```json
{
  "id": "a1b2c3d4-...",
  "status": "Completed",
  "cached": true,
  "message": "Recent result available (updated 2026-03-01T10:00:00Z). Returning cached data.",
  "data": { }
}
```

**202 Response (already running — Bonus 1):**

```json
{
  "id": "a1b2c3d4-...",
  "status": "Running",
  "message": "A search for this company is already in progress. Poll this record for results."
}
```

**400 Response:**

```json
{ "error": "companyName is required and must be a string." }
```

### GET `/rest/v1/company_mentions` (Supabase PostgREST)

Poll for results. Not custom code — Supabase's built-in REST API.

**Query:** `?id=eq.<uuid>&select=*`

**Headers:** `apikey` + `Authorization: Bearer <anon-key>`

**Successful result shape** (from PDF spec):

```json
{
  "id": "a1b2c3d4-...",
  "company_name": "Northvolt",
  "requestor": "analyst@fluna.co",
  "status": "Completed",
  "created_at": "2026-03-01T10:00:00Z",
  "updated_at": "2026-03-01T10:00:14Z",
  "mentions_output": {
    "companyName": "Northvolt",
    "searchDate": "March 2026",
    "totalMentionsFound": 3,
    "mentions": [ ],
    "overallSentiment": "negative",
    "keyThemes": ["bankruptcy", "restructuring", "European battery manufacturing"]
  }
}
```

**Failed result shape** (from PDF spec):

```json
{
  "id": "e5f6g7h8-...",
  "company_name": "Northvolt",
  "status": "Failed",
  "error_message": "Gemini API returned 429: quota exceeded"
}
```

## Internal Contract: n8n Webhook

Not a public API. Edge Function fires this to trigger background processing.

**POST** `http://localhost:5678/webhook/company-mention-monitor`

| Field | Type | Description |
|-------|------|-------------|
| `recordId` | UUID | Database record to update |
| `companyName` | string | Company to search for |
| `requestor` | string | Who requested |
| `supabaseUrl` | string | For n8n to write results back |
| `supabaseServiceKey` | string | For n8n to authenticate writes |
| `geminiApiKey` | string | For n8n to call Gemini API |

Fire-and-forget — Edge Function does NOT await the response.

## Duplicate Detection (Bonus 1)

Priority order on every submission:

1. Check for `Completed` result where `updated_at >= NOW() - 24 hours` → return cached (200)
2. Check for `Running` request → return existing ID (202)
3. Otherwise → INSERT new Running record, trigger n8n (202)

## CORS

```
Access-Control-Allow-Origin: *
Access-Control-Allow-Headers: authorization, x-client-info, apikey, content-type
```

## Error Handling

Every failure path updates the record to `status: 'Failed'` with `error_message`. The caller never gets a permanently stuck `Running` record (except catastrophic infra failure).
