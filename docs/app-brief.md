# App Brief — Company Mention Monitor

**Created:** 2026-03-03
**Status:** Approved

## Definition

- **Problem:** Analysts manually search for climate tech news about companies, taking 15-30 minutes per company with inconsistent results.
- **User:** Investment analysts at Fluna who need structured, recent news coverage about companies in the climate tech / cleantech space.
- **Success:** Analyst submits a company name, receives structured mentions (headline, date, source, URL, summary, sentiment, relevance) within 15 seconds, stored and retrievable.
- **Constraints:** Free-tier tools only (n8n open source, Supabase free, Gemini free API key). Must follow Fluna's automation pattern: Edge Function → n8n → Supabase.
- **Platforms:** API only (no frontend in scope).
- **Compliance:** None.

## Key Features

1. Submit a company name via POST → system searches web for climate/cleantech news → returns structured results
2. Asynchronous processing: immediate response with tracking ID, background AI processing, poll for results
3. Structured output: each mention has headline, date, source, URL, summary, sentiment, relevance rating, plus overall sentiment and key themes

## Bonus Features

1. Handle repeated submissions gracefully (deduplication / caching)
2. Result quality metric stored alongside output (score + breakdown)
3. Written reflection on improvements

## Out of Scope

- Frontend UI
- User authentication (service-role access only)
- Scheduled/automated monitoring
- Historical trend analysis

## Open Questions

- None — spec is fully defined by the Fluna assessment PDF.
