# Tech Stack — Company Mention Monitor

**Created:** 2026-03-03
**Phase:** Layout

## Defaults (from The Elixirs)

- Backend: FastAPI + Motor + asyncpg
- Frontend: Next.js App Router + Tailwind
- Testing: pytest, Playwright, schemathesis
- Infra: Docker, GitHub Actions, Makefile

## Overrides

| Component | Default | Override | Reason |
|-----------|---------|----------|--------|
| Backend | FastAPI (Python) | Supabase Edge Functions (Deno/TypeScript) | Fluna's stack — thin proxy pattern, Deno runtime |
| Orchestration | Custom backend logic | n8n workflow engine | Fluna's stack — visual workflow automation |
| Database | MongoDB + PostgreSQL | Supabase PostgreSQL only | Fluna's stack — managed Postgres with REST API, Realtime, RLS |
| AI | LiteLLM / Groq | Gemini 2.0 Flash + Google Search grounding | Assessment requirement — free tier, web search grounding |
| Frontend | Next.js | None | Assessment scope — API only |
| Testing | pytest + schemathesis | Manual validation + spec checking | No traditional test framework — Edge Functions + n8n workflow |
| Containerization | Docker | None | Not needed — Supabase hosted, n8n runs via npx |

## Approved: Yes

Stack dictated by Fluna's architecture and the assessment specification.
