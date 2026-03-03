# Company Mention Monitor — Project Handbook

> Built with The Elixirs framework. Adapted for Fluna's stack: Supabase + n8n + Gemini.

---

## Build Order (ELIXIRS)

1. **E**nvision — Define problem, users, success metrics → `docs/app-brief.md`
2. **L**ayout — Data schema, API contract, integrations → `docs/`
3. **I**ntegrate — Validate spec completeness before coding
4. **X**ecute — Build: migration SQL → Edge Function → n8n workflow
5. **I**nspect — Validate implementation against specs
6. **R**elease — README, setup docs, final deliverables
7. **S**ustain — Monitor, iterate, maintain

## Architecture (Fluna Pattern)

```
Frontend POST
  → Supabase Edge Function (thin proxy: validate, dedup, create record)
  → n8n Workflow (AI calls, parsing, quality scoring, DB updates)
  → Supabase Database (stores results)
```

- Workflows respond immediately to the caller (fire-and-forget)
- Records start as `Running`, update to `Completed` or `Failed`
- Frontend polls or uses Supabase Realtime for final result

## Tech Stack (Project Overrides)

| Layer | Default (Elixirs) | This Project | Reason |
|-------|-------------------|-------------|--------|
| Backend | FastAPI (Python) | Supabase Edge Functions (Deno/TS) | Fluna's stack — thin proxy pattern |
| Orchestration | Custom backend | n8n | Fluna's stack — workflow automation |
| Database | MongoDB + PostgreSQL | Supabase PostgreSQL | Fluna's stack — managed Postgres |
| AI | LiteLLM / Groq | Gemini 2.0 Flash + Google Search | Spec requirement — web search grounding |
| Frontend | Next.js | None (API-only) | Assessment scope |

## Naming Conventions

| Context | Convention | Example |
|---------|-----------|---------|
| DB tables | plural snake_case | `company_mentions` |
| DB columns | snake_case | `company_name`, `updated_at` |
| TS functions | camelCase | `jsonResponse()` |
| TS constants | UPPER_SNAKE | `CACHE_WINDOW_HOURS` |
| Section headers | `// ── Name ──` | `// ── Helpers ──` |

## Spec-Driven Development

Specs are source of truth. Code conforms to specs.

1. Layout writes specs → eXecute implements them
2. `docs/data-schema.md` → migration SQL
3. `docs/api-contract.md` → Edge Function
4. `docs/integrations.md` → n8n workflow

## Project Structure

```
fluna-take-home-segun-oni/
├── CLAUDE.md                          ← This file
├── Makefile                           ← Phase tracking + dev targets
├── docs/                             ← Specs (designed before code)
│   ├── app-brief.md                   ← Envision output
│   ├── data-schema.md                 ← Layout output
│   ├── api-contract.md                ← Layout output
│   ├── integrations.md                ← Layout output
│   ├── tech-stack.md                  ← Layout output
│   ├── edge-cases.md                  ← Layout output
│   └── test-report.md                 ← Inspect output
├── migrations/                        ← Database migrations
│   └── 001_create_company_mentions.sql
├── supabase/                          ← Edge Functions
│   └── functions/
│       └── submit-company-mention/
│           └── index.ts
├── company-mention-monitor.json       ← n8n workflow export
├── README.md                          ← Release deliverable
├── .env.example
└── .gitignore
```
