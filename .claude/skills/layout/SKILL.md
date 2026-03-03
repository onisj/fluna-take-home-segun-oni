---
name: layout
description: Run the Layout phase of the ELIXIRS workflow. Design the data schema, integrations map, and tech stack before building. Use after Envision is complete.
allowed-tools: Read, Write, Edit, Bash, Grep, Glob
disable-model-invocation: true
---

# Layout — ELIXIRS Phase 2

ultrathink

## Goal

Design before building. Produce a data schema, integrations map, tech stack proposal, and edge case documentation. This is where most "vibe coders" fail.

## Prerequisites

**Requires:** `/envision` must be complete. `docs/app-brief.md` must exist and be approved.

```bash
# Validate prerequisite
if [ ! -f docs/app-brief.md ]; then
    echo "❌ docs/app-brief.md not found. Run /envision first."
    exit 1
fi
echo "✓ App brief found. Proceeding with Layout."
```

## Process

### Step 1: Read Context

1. Read `docs/app-brief.md` for the approved brief
2. Read `goals/build_app.md` section "L — Layout"
3. Read `context/tech_stack.md` for default technology preferences

### Step 2: Data Schema

Design the source of truth. Write to `docs/data-schema.md`:

```markdown
# Data Schema — [Project Name]

## Collections/Tables

| Name | Fields | Notes |
|------|--------|-------|
| users | id, email, name, role, created_at | Primary user table |
| [resource] | id, user_id, title, content, created_at | User-owned resource |

## Relationships
- users 1:N [resource]

## Encrypted Fields (PII/PHI)
- users: email, phone

## Indexes
| Table | Index | Type | Notes |
|-------|-------|------|-------|
| users | email | unique | Login lookup |
| [resource] | user_id, created_at | compound | User's recent items |
```

### Step 3: Integrations Map

List every external connection in `docs/integrations.md`:

| Service | Purpose | Auth Type | Rate Limits | Notes |
|---------|---------|-----------|-------------|-------|
| MongoDB | Primary DB | Connection string | N/A | Motor async driver |
| PostgreSQL (Neon) | Analytics/audit | Connection string | N/A | asyncpg driver |
| Redis | Cache/sessions | Connection string | N/A | Fallback to in-memory |

### Step 4: Tech Stack Proposal

Default to The Elixirs stack (see `context/tech_stack.md`). Write to `docs/tech-stack.md`:

```markdown
# Tech Stack — [Project Name]

## Defaults (from The Elixirs)
- Backend: FastAPI + Motor + asyncpg
- Frontend: Next.js App Router + Tailwind
- [...]

## Overrides
- [Service]: Using [X] instead of [Y] because [reason]

## Approved: [Yes/No — get user sign-off]
```

### Step 5: API Contract

Design the full API surface BEFORE building routes. Write to `docs/api-contract.md`:

```markdown
# API Contract — [Project Name]

## Endpoints

| Endpoint | Method | Request Body | Response | Auth | Status Codes |
|----------|--------|-------------|----------|------|-------------|
| /v1/auth/register | POST | RegisterRequest | UserResponse | None | 201, 409, 422 |
| /v1/auth/login | POST | LoginRequest | TokenResponse | None | 200, 401 |
| /v1/users/me | GET | — | UserResponse | Bearer | 200, 401 |
| /v1/[resource] | GET | — | [Resource]ListResponse | Bearer | 200, 401 |
| /v1/[resource] | POST | Create[Resource]Request | [Resource]Response | Bearer | 201, 401, 422 |

## Request/Response Models

### RegisterRequest
- email: string (required)
- password: string (min 8 chars)
- name: string (required)

### UserResponse
- id: string
- email: string
- name: string
- created_at: datetime
```

Write Pydantic model stubs to match the contract (these become the OpenAPI spec when FastAPI serves them).

If web frontend: write Zod schema stubs in `docs/frontend-spec.md` matching the Pydantic models.

If mobile: write TypeScript interfaces in `docs/mobile-spec.md` matching the API responses.

### Step 6: Frontend Spec (if web project)

Write to `docs/frontend-spec.md`:

```markdown
# Frontend Spec — [Project Name]

## Pages
| Page | Route | Auth Required | Description |
|------|-------|--------------|-------------|
| Home | / | No | Landing page |
| Dashboard | /dashboard | Yes | Main user view |

## Components
| Component | Props | Used On |
|-----------|-------|---------|
| Navbar | user?: User | All pages |

## State Management
- Auth state: React context + JWT in cookies
- Server state: Server actions (Next.js)
```

### Step 7: Specification Checklist

**All specs must exist before Layout is complete:**

```
[ ] docs/data-schema.md — All collections/tables with fields, types, indexes
[ ] docs/api-contract.md — All endpoints with request/response shapes
[ ] docs/frontend-spec.md — Page list, component tree, state management (if web)
[ ] docs/mobile-spec.md — Screen list, navigation, offline behavior (if mobile)
[ ] docs/agent-spec.md — Agent purpose, tools, guardrails (if AI features)
```

Run `/validate-specs` to confirm all specs are complete before proceeding.

### Step 8: Edge Cases

Document what could break in `docs/edge-cases.md`:
- API rate limits
- Auth token expiry
- Database connection timeout
- Invalid user input
- Service unavailability

### Step 9: Phase Plan

Create the Makefile phase plan — numbered phases tracking build progress.

```makefile
# ── Phase 1: Database Schema ─────────
.PHONY: phase-1
phase-1: ## Database schema and indexes

# ── Phase 2: Repository Layer ─────────
.PHONY: phase-2
phase-2: ## Typed async repo functions
```

## Example Output

After Layout, your `docs/` folder should contain:

```
docs/
├── app-brief.md        ← from Envision
├── data-schema.md      ← tables, relationships, indexes
├── api-contract.md     ← all endpoints with request/response shapes
├── frontend-spec.md    ← pages, components, state management (if web)
├── mobile-spec.md      ← screens, navigation (if mobile)
├── agent-spec.md       ← agent purpose, tools, guardrails (if AI)
├── integrations.md     ← every external connection
├── tech-stack.md       ← approved stack with any overrides
└── edge-cases.md       ← what could break
```

## Edge Cases

- **User wants a stack not in The Elixirs defaults** — Document it as an override with reasoning. The framework is flexible.
- **Schema is complex (20+ tables)** — Break data-schema.md into sections by domain. Don't let it become unreadable.
- **No database needed** — Still write a minimal schema. Even static sites often add a DB later.
- **Dual-database split unclear** — Default: MongoDB for documents/chat, PostgreSQL for structured/audit. Ask if unsure.
- **API contract too large** — Group endpoints by resource. Keep one table per resource.
- **Frontend and backend developed by different teams** — The API contract is the shared source of truth. Both teams must agree on it before building.

## Output

- `docs/data-schema.md` — Approved data schema
- `docs/api-contract.md` — Approved API contract with endpoint shapes
- `docs/frontend-spec.md` — Frontend specification (if web)
- `docs/integrations.md` — All external connections mapped
- `docs/tech-stack.md` — Approved technology choices
- `docs/edge-cases.md` — Failure modes documented
- Phase plan in Makefile
- Ready to proceed to `/integrate`

## First-Run Setup

No external dependencies. Ensure `context/tech_stack.md` exists in project root or in `~/Projects/the-elixirs-framework/`.
