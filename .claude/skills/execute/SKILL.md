---
name: execute
description: Run the eXecute phase of the ELIXIRS workflow. Build the application following the strict build order — database, repos, auth, routes, middleware, frontend. Use after Integrate is complete.
allowed-tools: Read, Write, Edit, Bash, Grep, Glob
disable-model-invocation: true
---

# eXecute — ELIXIRS Phase 4

ultrathink

## Goal

Build the actual application with proper architecture. Follow the strict build order — never build UI for data structures that don't exist.

## Prerequisites

**Requires:** `/integrate` must be complete. All connections must be validated.

```bash
# Validate prerequisites
for f in docs/app-brief.md docs/data-schema.md docs/integrations.md; do
    if [ ! -f "$f" ]; then
        echo "❌ $f not found. Complete previous phases first."
        echo "   Run: /envision → /layout → /integrate → /execute"
        exit 1
    fi
done
echo "✓ All prerequisite docs found. Ready to build."
```

## Dynamic Context

Project state:

!`ls docs/*.md 2>/dev/null | xargs -I{} basename {} | tr '\n' ', '`
!`cat docs/app-brief.md 2>/dev/null | head -5`

## Process

### Step 1: Read All Design Docs and Specs

1. Read `docs/app-brief.md` — what we're building
2. Read `docs/data-schema.md` — the data model
3. Read `docs/api-contract.md` — the API specification (endpoints, request/response shapes)
4. Read `docs/frontend-spec.md` — frontend pages and components (if web)
5. Read `docs/integrations.md` — connections
6. Read `docs/tech-stack.md` — approved stack
7. Read `goals/build_app.md` section "X — eXecute"
8. Read `args/defaults.yaml` — behavior settings

**The specs in docs/ are the acceptance criteria.** Implement to match them exactly.

### Step 2: Project Structure

Set up the monorepo convention:
```
project_name/
├── CLAUDE.md
├── Makefile
├── .env.example
├── project_backend/
│   ├── Dockerfile
│   ├── pyproject.toml
│   └── src/project_name/
│       ├── api/v1/          # Route files (one per resource)
│       ├── auth/            # Auth service, permissions, tokens
│       ├── db/
│       │   ├── core.py      # Database client singleton
│       │   ├── repositories/ # Typed async repo functions
│       │   └── models.py    # Pydantic models
│       ├── common/          # Exceptions, encryption, logging
│       ├── middleware/      # Rate limiting, correlation IDs
│       └── integrations/    # External service clients
├── project_web_frontend/    (if web)
│   └── src/
└── project_mobile/          (if mobile)
    └── app/
```

### Step 3: Build in Order (Strict)

**Run each sub-phase as a separate step. Verify it works before moving to the next.**

1. **Database schema** — Collections/tables, indexes, migrations
   - Spec check: match `docs/data-schema.md` exactly (tables, fields, indexes)
   - Verify: run a test query, confirm indexes exist
2. **Repository layer** — Async typed functions, plain dict returns
   - Verify: call a repo function, confirm it returns data
3. **Auth layer** — Registration, login, dual JWT, permissions
   - Spec check: auth endpoints match `docs/api-contract.md`
   - Verify: register → login → get access token → call protected route
4. **API routes** — One file per resource, FastAPI dependency injection
   - Spec check: every endpoint in `docs/api-contract.md` has a matching route
   - Spec check: Pydantic request/response models match the contract shapes
   - Verify: `curl localhost:8000/docs` shows all endpoints
5. **Middleware** — Rate limiting, correlation IDs, error handling
   - Verify: send bad request, confirm structured error response
6. **Frontend** — UI components, pages, server actions
   - Spec check: pages match `docs/frontend-spec.md`, Zod schemas mirror Pydantic models
   - Verify: `npm run dev` shows the app, click through flows

### Architecture Rules

- Async throughout — `async/await` everywhere, async drivers only
- Repository pattern — no direct DB calls from routes
- Custom exception hierarchy — all errors carry `message` + `status_code`
- Structured logging — structlog, never print()
- Field-level encryption — Fernet for PII/PHI data

### Step 4: Track Progress

Update Makefile targets for each phase as it completes:
```makefile
# ── Phase 1: Database Schema ─────────
.PHONY: phase-1-schema
phase-1-schema:
	@echo "Phase 1: Database schema — DONE"
```

### Step 5: Smoke Test

After building, run a quick smoke test before declaring done:

```bash
# Start the backend
cd project_backend && uvicorn src.project_name.main:app --port 8000 &
sleep 2

# Hit the health endpoint
curl -s http://localhost:8000/health | python3 -m json.tool

# Hit the docs
curl -s -o /dev/null -w "%{http_code}" http://localhost:8000/docs

# Kill the server
kill %1
```

## Edge Cases

- **Schema changes mid-build** — Update `docs/data-schema.md` first, then update repos, then routes. Don't patch ad-hoc.
- **Auth not needed** — Skip Phase 3, but still add middleware for error handling.
- **No frontend** — Stop after Phase 5 (API-only). Still run smoke test.
- **Multiple databases** — Build MongoDB repos and PostgreSQL repos separately. Keep them in distinct files.
- **Build takes multiple sessions** — Makefile phase tracking persists. Pick up where you left off.

## Output

- Working application with functional database, repos, auth, API, and frontend
- All phases tracked in Makefile
- Smoke test passing
- Ready to proceed to `/inspect`

## First-Run Setup

Ensure these are installed:
```bash
# Python backend
pip install fastapi uvicorn motor asyncpg structlog pydantic[email] python-jose passlib[argon2]

# Frontend (if applicable)
cd project_web_frontend && npm install
```
