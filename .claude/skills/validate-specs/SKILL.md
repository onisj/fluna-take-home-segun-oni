---
name: validate-specs
description: Validate that project specs are complete, consistent, and match the implementation. Checks API contracts, data schemas, and type alignment between Pydantic and Zod. Use before eXecute or anytime to check spec health.
argument-hint: [scope]
allowed-tools: Read, Write, Edit, Bash, Grep, Glob
disable-model-invocation: true
---

# Validate Specs

ultrathink

## Goal

Check that all specification documents exist, are complete, and align with the actual code. Catch spec drift before it causes bugs.

## Prerequisites

**Requires:** At least `/layout` must be complete. `docs/` directory must have spec files.

```bash
if [ ! -d "docs" ]; then
    echo "❌ No docs/ directory found. Run /layout first."
    exit 1
fi
echo "✓ docs/ directory found. Checking specs..."
```

## Inputs

- `$ARGUMENTS` — Optional: scope to validate.
  - Example: `/validate-specs` — full validation across all specs
  - Example: `/validate-specs api` — validate API contract only
  - Example: `/validate-specs frontend` — validate frontend specs only
  - Example: `/validate-specs drift` — check spec drift against code
  - If empty: run full validation

## Process

**IMPORTANT**: Run each check as a separate step. Report results incrementally.

### Step 1: Check Spec Files Exist

```bash
echo "=== Spec File Check ==="
for f in docs/data-schema.md docs/api-contract.md; do
    if [ -f "$f" ]; then
        echo "  [✓] $f"
    else
        echo "  [✗] $f — MISSING"
    fi
done

# Optional specs (only flag if relevant project features exist)
for f in docs/frontend-spec.md docs/mobile-spec.md docs/agent-spec.md; do
    if [ -f "$f" ]; then
        echo "  [✓] $f"
    fi
done
```

### Step 2: Check Spec Completeness

Read each existing spec file and verify it has substantive content (not just a template header):

- `docs/data-schema.md` — Must have at least one table/collection defined with fields
- `docs/api-contract.md` — Must have at least one endpoint listed with method, path, and response shape
- `docs/frontend-spec.md` — Must list pages and components (if web project)
- `docs/mobile-spec.md` — Must list screens and navigation (if mobile project)
- `docs/agent-spec.md` — Must define purpose, inputs, outputs, tools (if AI project)

Flag any spec that exists but is empty or template-only.

### Step 3: Validate API Contract Against Code

```bash
echo "=== API Contract vs Code ==="

# Find all Pydantic models
grep -rn "class.*BaseModel" --include="*.py" src/ 2>/dev/null || echo "No Pydantic models found"

# Find all route definitions
grep -rn "@router\.\(get\|post\|put\|patch\|delete\)" --include="*.py" src/ 2>/dev/null || echo "No FastAPI routes found"

# Find all Zod schemas (if frontend exists)
grep -rn "z\.object\|z\.string\|z\.number" --include="*.ts" --include="*.tsx" src/ 2>/dev/null | head -20 || echo "No Zod schemas found"
```

For each endpoint in `docs/api-contract.md`:
- [ ] A corresponding route exists in the code
- [ ] The Pydantic request/response models exist and match the contract
- [ ] Status codes in the contract match what the route actually returns

For each route in the code:
- [ ] A corresponding entry exists in `docs/api-contract.md`
- [ ] Flag any undocumented endpoints (spec drift)

### Step 4: Validate Pydantic ↔ Zod Alignment (if frontend exists)

Compare Pydantic response models against Zod schemas:
- Same field names
- Compatible types (str↔string, int↔number, bool↔boolean, Optional↔nullable)
- No fields missing in either direction

Flag mismatches — these cause runtime type errors between frontend and backend.

### Step 5: Run Contract Tests (if server running)

```bash
# Check if the server is running
if curl -s http://localhost:8000/health > /dev/null 2>&1; then
    echo "Server detected. Running contract tests..."

    # Export OpenAPI schema
    curl -s http://localhost:8000/openapi.json > /tmp/openapi.json

    # Run schemathesis
    schemathesis run /tmp/openapi.json --base-url http://localhost:8000 --checks all 2>/dev/null || echo "schemathesis not installed. Run: pip install schemathesis"
else
    echo "⚠ Server not running. Skipping contract tests. Start server first for full validation."
fi
```

### Step 6: Generate Report

Print a clear summary:

```
=== Spec Validation Report ===

Spec Files:
  [✓] docs/data-schema.md — 4 tables, 12 fields
  [✓] docs/api-contract.md — 8 endpoints documented
  [✗] docs/frontend-spec.md — MISSING (web frontend exists)

API Contract:
  [✓] 8/8 documented endpoints have matching routes
  [✗] 2 undocumented routes found (spec drift):
      - POST /v1/webhooks/stripe
      - GET /v1/health

Type Alignment:
  [✓] UserResponse: Pydantic ↔ Zod match
  [✗] ConversationResponse: Zod missing "metadata" field

Contract Tests:
  [✓] schemathesis: 847 test cases passed, 0 failures

Status: 2 ISSUES FOUND — fix before proceeding
```

## Example Output

```
$ /validate-specs

=== Spec Validation Report ===

Spec Files:
  [✓] docs/data-schema.md — 3 tables defined
  [✓] docs/api-contract.md — 6 endpoints documented
  [✓] docs/frontend-spec.md — 4 pages, 8 components
  [—] docs/mobile-spec.md — N/A (no mobile)
  [—] docs/agent-spec.md — N/A (no AI features)

API Contract vs Code:
  [✓] All 6 endpoints have matching routes
  [✓] All routes are documented

Pydantic ↔ Zod Alignment:
  [✓] UserResponse — match
  [✓] ItemResponse — match
  [✓] TokenResponse — match

Contract Tests:
  [⚠] Server not running — start backend to run schemathesis

Status: ALL SPECS VALID ✓
```

## Edge Cases

- **No code exists yet (pre-eXecute)** — Only check spec file existence and completeness. Skip code alignment checks.
- **Server not running** — Skip schemathesis. Report what can be validated statically.
- **No frontend** — Skip Zod alignment and frontend-spec checks.
- **Spec has changed since last build** — Flag it. Spec changes may require code updates.
- **schemathesis not installed** — Suggest installation: `pip install schemathesis`.
- **Very large API (50+ endpoints)** — Group results by resource. Don't output 50 individual lines.

## Output

- Spec validation report (printed to terminal)
- Clear list of issues to fix
- No files created (this is a read-only validation tool)

## First-Run Setup

```bash
# Contract testing tool
pip install schemathesis

# Verify Pydantic and Zod are available
python3 -c "import pydantic; print(f'Pydantic {pydantic.__version__}')"
```
