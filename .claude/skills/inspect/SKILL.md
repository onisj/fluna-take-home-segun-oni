---
name: inspect
description: Run the Inspect phase of the ELIXIRS workflow. Test the application — functional, integration, security, and edge cases. Use after eXecute is complete.
allowed-tools: Read, Write, Edit, Bash, Grep, Glob
disable-model-invocation: true
---

# Inspect — ELIXIRS Phase 5

ultrathink

## Goal

Test before shipping. This is the step most skip entirely. Run functional, integration, security, and edge case tests. Produce a test report.

## Prerequisites

**Requires:** `/execute` must be complete. Application must be buildable and runnable.

```bash
# Quick check — does the project have source code?
if [ -d "*/src" ] || [ -d "src" ]; then
    echo "✓ Source code found. Running inspection."
else
    echo "⚠ No src/ directory found. Is /execute complete?"
fi
```

## Dynamic Context

Test infrastructure:

!`ls **/tests/ 2>/dev/null | head -5`
!`ls **/playwright/ 2>/dev/null | head -5`
!`cat **/pyproject.toml 2>/dev/null | grep -A5 "\[tool.pytest" | head -6`

## Process

**IMPORTANT**: Run each test category as a separate Bash call so results are visible incrementally. Do NOT run everything at once.

### Step 1: Read Context

1. Read `goals/build_app.md` section "I — Inspect"
2. Understand the project structure and what was built

### Step 2: Functional Testing

```bash
# Backend tests — run separately so output is visible
cd project_backend && python -m pytest tests/ -v --tb=short
```

```bash
# Frontend tests (if applicable)
cd project_web_frontend && npx playwright test
```

```bash
# Mobile tests (if applicable)
cd project_mobile && npx jest
```

Verify each:
- [ ] All endpoints return correct responses
- [ ] Data saves and retrieves correctly
- [ ] Auth flow works (register → login → protected route)
- [ ] Error states handled (400, 401, 403, 404, 500)

### Step 3: Integration Testing

- [ ] API calls succeed end-to-end
- [ ] Auth persists across sessions (token refresh works)
- [ ] Rate limits not exceeded
- [ ] Database queries perform within acceptable time (<200ms)

### Step 3b: Contract Testing

Validate that the running API matches its own specification:

```bash
# Export OpenAPI schema from the running server
curl -s http://localhost:8000/openapi.json > /tmp/openapi.json
echo "OpenAPI schema exported"
```

```bash
# Run schemathesis — auto-generates test cases from the spec
schemathesis run /tmp/openapi.json --base-url http://localhost:8000 --checks all
```

Also validate:
- [ ] Every endpoint in `docs/api-contract.md` exists in the OpenAPI schema
- [ ] No undocumented endpoints in the code (check for spec drift)
- [ ] Zod schemas on the frontend match Pydantic response models (if web project)

If schemathesis is not installed: `pip install schemathesis`
If server is not running: start it first, or skip contract tests and note in the report.

### Step 4: Security Testing

- [ ] Input validation (SQL/NoSQL injection attempts rejected)
- [ ] JWT tampering rejected (modify payload, check 401)
- [ ] Unauthorized access blocked (IDOR, privilege escalation)
- [ ] Sensitive data encrypted at rest
- [ ] PII not leaked in logs
- [ ] Webhook signatures verified (if applicable)

```bash
# Run security linters — separately
cd project_backend && bandit -r src/ -ll
```

```bash
cd project_backend && pip-audit
```

### Step 5: Edge Case Testing

- [ ] Invalid input handled gracefully (empty strings, nulls, special chars)
- [ ] Empty states display correctly (no data yet)
- [ ] Network errors show user feedback
- [ ] Long text doesn't break layout
- [ ] Concurrent requests handled (no race conditions)

### Step 6: Generate Test Report

Write results to `docs/test-report.md`:

```markdown
# Test Report — [Project Name]

**Date:** [date]
**Phase:** Inspect (ELIXIRS Phase 5)

## Summary
| Category | Passed | Failed | Skipped |
|----------|--------|--------|---------|
| Functional | X | Y | Z |
| Integration | X | Y | Z |
| Contract | X | Y | Z |
| Security | X | Y | Z |
| Edge Cases | X | Y | Z |
| **Total** | **X** | **Y** | **Z** |

## Coverage
- Backend: X% line coverage
- Frontend: X% component coverage

## Results

### Functional Tests — PASS ✓
- All 12 endpoints returning correct responses
- Auth flow working end-to-end

### Integration Tests — PASS ✓
- API → Database round-trip: avg 45ms

### Contract Tests — PASS ✓
- schemathesis: X test cases generated, 0 failures
- API matches OpenAPI spec
- Zod schemas align with Pydantic models

### Security Tests — 1 FINDING
- **[MEDIUM]** CORS allows wildcard in development config
  - Fix: Restrict to frontend origin in production

### Edge Cases — PASS ✓
- Empty states rendering correctly

## Issues Found
1. [Issue] — [Status: FIXED / OPEN / DEFERRED]

## Recommendation
[READY TO SHIP / NEEDS FIXES]
```

## Edge Cases

- **No tests exist yet** — Generate them first with `/generate-tests`, then run `/inspect`.
- **Tests fail on CI but pass locally** — Check environment differences (env vars, DB state, network).
- **Security linter not installed** — Install: `pip install bandit pip-audit`.
- **Flaky tests** — Run 3x. If it fails intermittently, it's a concurrency or timing issue — fix it, don't ignore it.

## Output

- `docs/test-report.md` — Full test results with pass/fail counts
- All critical tests passing
- Security issues identified and addressed
- Clear recommendation: ship or fix
- Ready to proceed to `/release`

## First-Run Setup

```bash
# Python testing tools
pip install pytest pytest-asyncio pytest-cov bandit pip-audit hypothesis

# Contract testing
pip install schemathesis

# Frontend testing (if applicable)
cd project_web_frontend && npx playwright install
```
