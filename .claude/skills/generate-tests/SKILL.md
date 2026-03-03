---
name: generate-tests
description: Auto-generate comprehensive tests for the current project. Covers unit, integration, security, and edge case tests. Use when you need tests for new or existing code.
argument-hint: [file-or-module]
allowed-tools: Read, Write, Edit, Bash, Grep, Glob
disable-model-invocation: true
---

# Generate Tests

ultrathink

## Goal

Generate comprehensive tests for the project. Cover unit, integration, security, and edge cases. Follow the project's existing test patterns. Tests should pass on first run.

## Inputs

- `$ARGUMENTS` — Optional: specific file, module, or feature to test.
  - Example: `/generate-tests src/auth/service.py` — tests only auth service
  - Example: `/generate-tests api` — tests all API endpoints
  - If empty: generate tests for all untested code

## Process

### Step 0: Detect Project Type

```bash
# What kind of project is this?
if [ -f "pyproject.toml" ] || [ -f "setup.py" ]; then echo "Python project detected"; fi
if [ -f "package.json" ]; then echo "Node.js project detected"; fi
if [ -f "Cargo.toml" ]; then echo "Rust project detected"; fi
```

### Step 1: Understand Existing Patterns

1. Read `CLAUDE.md` or `pyproject.toml` / `package.json` to understand the stack
2. Find existing tests to match style:
   ```bash
   find . -name "test_*" -o -name "*_test.py" -o -name "*.test.ts" -o -name "*.spec.ts" 2>/dev/null | grep -v node_modules | head -20
   ```
3. Read 2-3 existing test files to understand conventions (fixtures, naming, structure)

### Step 2: Find Untested Code

```bash
# Python — find source files without corresponding tests
find src/ -name "*.py" ! -name "__init__.py" 2>/dev/null | while read f; do
    test_name="test_$(basename $f)"
    if ! find tests/ -name "$test_name" 2>/dev/null | grep -q .; then
        echo "UNTESTED: $f"
    fi
done
```

If `$ARGUMENTS` specified, focus only on that file/module.

### Step 3: Generate Tests

For each untested module, generate:

**Python (pytest):**
- Unit tests for each public function
- Integration tests for API endpoints (use `httpx.AsyncClient`)
- Security tests (injection, auth bypass, IDOR)
- Edge cases (empty input, boundary values, concurrent access)
- Use `pytest.mark.asyncio` for async functions
- Use fixtures for database setup/teardown
- Match naming: `test_<module>.py` → `tests/test_<module>.py`

**TypeScript (Playwright / Jest):**
- Component tests for UI elements
- E2E tests for critical user flows
- API integration tests
- Match naming: `<component>.test.ts` or `<component>.spec.ts`

### Step 4: Run and Verify

**Run each test file separately so failures are visible:**

```bash
# Python — run one file at a time
python -m pytest tests/test_auth.py -v --tb=short
```

```bash
python -m pytest tests/test_users.py -v --tb=short
```

Fix any failing tests before finishing.

### Step 5: Coverage Report

```bash
# Python
python -m pytest tests/ --cov=src/ --cov-report=term-missing

# TypeScript
npx jest --coverage
```

## Test Categories

| Category | What to Test | Priority | Example |
|----------|-------------|----------|---------|
| Unit | Individual functions, pure logic | High | `test_hash_password_returns_argon2_string` |
| Integration | API endpoints, DB operations | High | `test_create_user_returns_201` |
| Security | Injection, auth bypass, IDOR, JWT tampering | High | `test_nosql_injection_blocked` |
| Edge Cases | Empty input, long strings, nulls, concurrency | Medium | `test_empty_email_returns_422` |
| Property-Based | Random inputs with hypothesis | Low | `test_serialization_roundtrip` |

## Example Output

For an auth module, generated tests look like:

```python
# tests/test_auth_service.py

import pytest
from httpx import AsyncClient

@pytest.mark.asyncio
async def test_register_creates_user(client: AsyncClient):
    response = await client.post("/v1/auth/register", json={
        "email": "test@example.com",
        "password": "SecurePass123!",
        "name": "Test User"
    })
    assert response.status_code == 201
    assert "id" in response.json()

@pytest.mark.asyncio
async def test_register_duplicate_email_returns_409(client: AsyncClient):
    # Register first
    await client.post("/v1/auth/register", json={...})
    # Register again — should conflict
    response = await client.post("/v1/auth/register", json={...})
    assert response.status_code == 409

@pytest.mark.asyncio
async def test_login_wrong_password_returns_401(client: AsyncClient):
    response = await client.post("/v1/auth/login", json={
        "email": "test@example.com",
        "password": "wrong"
    })
    assert response.status_code == 401

@pytest.mark.asyncio
async def test_jwt_tampering_rejected(client: AsyncClient):
    """Modify JWT payload — should be rejected."""
    token = "eyJ..."  # valid token
    tampered = token[:-5] + "XXXXX"
    response = await client.get("/v1/users/me",
        headers={"Authorization": f"Bearer {tampered}"})
    assert response.status_code == 401
```

## Edge Cases

- **No existing tests** — Create `tests/` directory and `conftest.py` with base fixtures first.
- **Async codebase** — Use `pytest-asyncio` and `@pytest.mark.asyncio` on all test functions.
- **Database-dependent tests** — Use a test database (separate from dev). Create fixtures for setup/teardown.
- **Flaky tests** — Never generate tests that depend on timing, network, or external services. Mock external calls.
- **Huge codebase** — Focus on high-priority modules first (auth, payments, user data). Don't try to test everything at once.

## Output

- Test files written following project conventions
- All tests passing
- Coverage summary printed
- Untested files listed (if any remain)

## First-Run Setup

```bash
# Python
pip install pytest pytest-asyncio pytest-cov httpx hypothesis bandit

# TypeScript
npm install -D jest @testing-library/react @testing-library/jest-dom
# or
npx playwright install
```
