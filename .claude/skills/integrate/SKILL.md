---
name: integrate
description: Run the Integrate phase of the ELIXIRS workflow. Validate all database connections, API keys, and external services before building. Use after Layout is complete.
allowed-tools: Read, Write, Edit, Bash, Grep, Glob
disable-model-invocation: true
---

# Integrate — ELIXIRS Phase 3

## Goal

Validate ALL connections BEFORE building. Nothing worse than building for 2 hours then discovering the API doesn't work.

## Prerequisites

**Requires:** `/layout` must be complete. `docs/integrations.md` must exist.

```bash
# Validate prerequisite
if [ ! -f docs/integrations.md ]; then
    echo "❌ docs/integrations.md not found. Run /layout first."
    exit 1
fi
echo "✓ Integrations map found. Validating connections..."
```

## Dynamic Context

Current environment state:

!`ls .env 2>/dev/null && echo ".env exists" || echo "⚠ No .env file found"`
!`ls .env.example 2>/dev/null && echo ".env.example exists" || echo "⚠ No .env.example file found"`

## Process

**IMPORTANT**: Run each validation as a separate Bash call so the user sees results incrementally. Do NOT chain all checks into one command.

### Step 1: Environment Setup

```bash
if [ ! -f .env ]; then
    echo "No .env file found. Creating from .env.example..."
    cp .env.example .env 2>/dev/null || echo "No .env.example either — create .env manually"
fi
```

Verify all required environment variables are set. Cross-reference against `docs/integrations.md`. List any missing ones.

### Step 2: Test Each Connection (One at a Time)

**Database — MongoDB:**
```bash
python3 -c "from motor.motor_asyncio import AsyncIOMotorClient; import asyncio; asyncio.run(AsyncIOMotorClient('$MONGO_URI').admin.command('ping')); print('MongoDB: ✓ OK')"
```

**Database — PostgreSQL (Neon):**
```bash
python3 -c "import asyncpg, asyncio; asyncio.run(asyncpg.connect('$DATABASE_URL')); print('PostgreSQL: ✓ OK')"
```

**Database — Redis:**
```bash
python3 -c "import redis; r = redis.from_url('$REDIS_URL'); r.ping(); print('Redis: ✓ OK')"
```

**APIs:** Test each external API from `docs/integrations.md` with a simple GET/health check. Verify response format matches expectations. Document rate limits.

**Docker (if applicable):**
```bash
docker-compose up -d && docker-compose ps
```

### Step 2b: Validate Spec Completeness

Before proceeding to eXecute, verify all specification documents from Layout are present and substantive:

```bash
echo "=== Spec Completeness Check ==="
for f in docs/data-schema.md docs/api-contract.md; do
    if [ -f "$f" ] && [ -s "$f" ]; then
        lines=$(wc -l < "$f" | tr -d ' ')
        echo "  [✓] $f ($lines lines)"
    elif [ -f "$f" ]; then
        echo "  [✗] $f — exists but EMPTY"
    else
        echo "  [✗] $f — MISSING (required)"
    fi
done

# Check optional specs only if relevant directories exist
if [ -d "*web_frontend*" ] || [ -d "*frontend*" ]; then
    [ -f docs/frontend-spec.md ] && echo "  [✓] docs/frontend-spec.md" || echo "  [✗] docs/frontend-spec.md — MISSING (frontend exists)"
fi
```

Verify:
- [ ] `docs/api-contract.md` has at least one endpoint with request/response shapes
- [ ] `docs/data-schema.md` has at least one table/collection with fields
- [ ] Spec documents match each other (API contract references tables from data schema)

If specs are incomplete, go back to `/layout` before proceeding.

### Step 3: Report Results

Print a clear checklist:
```
Integration Results:
  [✓] MongoDB connection — OK (ping: 12ms)
  [✓] PostgreSQL connection — OK (Neon, us-east-1)
  [✗] Redis connection — FAILED (connection refused)
  [✓] API keys verified — 3/3 set
  [✓] .env.example — up to date

Status: 1 FAILURE — fix before proceeding to /execute
```

### Step 4: Fix Failures

If anything fails, fix it before proceeding. Do NOT move to eXecute with broken connections.

Common fixes:
- **Connection refused** — Service not running. Start it or check the URL.
- **Auth failed** — Wrong credentials in `.env`. Check the provider dashboard.
- **Timeout** — Network issue or wrong region. Check firewall/VPN.
- **Module not found** — Missing Python package. `pip install <package>`.

## Example Output

```
Integration Results:
  [✓] MongoDB — OK (Atlas, ap-southeast-1)
  [✓] PostgreSQL — OK (Neon, us-east-2)
  [✓] Redis — OK (Upstash, us-east-1)
  [✓] OpenAI API — OK (gpt-4o accessible)
  [✓] Sentry DSN — OK (project linked)
  [✓] .env.example — 8/8 variables set

Status: ALL PASSED ✓ — ready for /execute
```

## Edge Cases

- **No database needed** — Skip DB checks, but still verify API keys and env vars.
- **Local dev only (no cloud)** — Use localhost connection strings. Docker-compose should provide everything.
- **Missing Python packages** — Install them before testing: `pip install motor asyncpg redis`.
- **Neon cold start** — First connection to Neon may take 2-3 seconds. This is normal, not a failure.
- **Rate-limited API** — Don't burn credits on validation. A simple auth check is enough.

## Output

- All connections validated and passing
- `.env.example` updated with all required variables
- Docker services running (if applicable)
- Ready to proceed to `/execute`

## First-Run Setup

Ensure these Python packages are installed for connection testing:
```bash
pip install motor asyncpg redis
```

If using Docker, ensure Docker Desktop is running.
