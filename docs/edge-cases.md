# Edge Cases — Company Mention Monitor

**Created:** 2026-03-03
**Phase:** Layout

## Input Validation

| Case | Handling |
|------|----------|
| Missing `companyName` | 400: "companyName is required and must be a string." |
| Missing `requestor` | 400: "requestor is required and must be a string." |
| Empty string `companyName` | 400 (falsy check catches empty strings) |
| Non-POST method | 405: "Method not allowed. Use POST." |
| Invalid JSON body | 500 with parse error details |
| Company name with whitespace | Trimmed before processing and storage |

## Duplicate Submissions (Bonus 1)

| Case | Handling |
|------|----------|
| Same company submitted twice within 24h (completed) | Return cached result (200) |
| Same company submitted while already running | Return existing running ID (202) |
| Same company submitted after 24h | Start new search |
| Rapid-fire duplicate submissions | Second request sees Running record, returns its ID |

## AI / Gemini Failures

| Case | Handling |
|------|----------|
| Gemini API returns 429 (rate limit) | `continueOnFail` catches, record marked Failed |
| Gemini safety filter blocks response | Detected via `finishReason: 'SAFETY'`, record marked Failed |
| Gemini returns no candidates | Caught in try/catch, record marked Failed |
| Gemini response not valid JSON | `JSON.parse` throws, caught, record marked Failed |
| Gemini response missing `mentions` array | Normalized to empty array, processing continues |
| Gemini returns markdown code blocks around JSON | Stripped before parsing |

## Infrastructure Failures

| Case | Handling |
|------|----------|
| n8n is down / webhook unreachable | Edge Function `fetch().catch()` updates record to Failed |
| Supabase DB insert fails | Edge Function returns 500 |
| n8n PATCH to Supabase fails | Record stays Running (orphaned) |
| Edge Function timeout | Deno runtime handles — unlikely since fire-and-forget |

## Orphaned Records

If the final PATCH from n8n to Supabase fails, the record stays `Running` forever. In production, add a scheduled cleanup job that marks records older than 5 minutes with status `Running` as `Failed` (timeout assumed).

## Quality Score Edge Cases

| Case | Handling |
|------|----------|
| Zero mentions found | All quality dimensions score 0 |
| All mentions from same source | Source diversity score is low |
| Mentions without dates | Recency score penalized |
| Non-climate company searched | Relevance score is low (most mentions scored `low` relevance) |
