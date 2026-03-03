---
name: security-audit
description: Run a security audit on the current project. Checks for secrets, vulnerabilities, injection risks, auth issues, and dependency problems. Use before release or on demand.
argument-hint: [focus-area]
context: fork
agent: general-purpose
allowed-tools: Read, Write, Edit, Bash, Grep, Glob
disable-model-invocation: true
---

# Security Audit

ultrathink

## Goal

Audit the project for security vulnerabilities. Check for leaked secrets, injection risks, auth weaknesses, and dependency vulnerabilities. Produce a report with findings and fixes.

## Inputs

- `$ARGUMENTS` — Optional: focus area for the audit.
  - Example: `/security-audit auth` — focus on auth security
  - Example: `/security-audit dependencies` — focus on dependency audit
  - If empty: full audit across all categories

## Process

**IMPORTANT**: Run each scan as a separate Bash call. Show results incrementally — don't chain into one opaque command.

### Step 1: Secrets Scan

```bash
# Check for hardcoded secrets in source
grep -rn "password\s*=\|secret\s*=\|api_key\s*=\|token\s*=" --include="*.py" --include="*.ts" --include="*.tsx" --include="*.js" . | grep -v node_modules | grep -v ".git" | grep -v __pycache__ | grep -v test
```

```bash
# Check for .env files committed to git
git log --all --diff-filter=A -- "*.env" "*.pem" "*.key" "*credentials*" 2>/dev/null
```

```bash
# Check for high-entropy strings (potential secrets)
grep -rn "sk-\|sk_live\|pk_live\|AKIA\|ghp_\|gho_" --include="*.py" --include="*.ts" --include="*.env" . 2>/dev/null | grep -v node_modules
```

Flag any hardcoded credentials. They should be in `.env` only.

### Step 2: Dependency Audit

```bash
# Python
pip-audit 2>/dev/null || echo "⚠ pip-audit not installed. Run: pip install pip-audit"
```

```bash
bandit -r src/ -ll 2>/dev/null || echo "⚠ bandit not installed. Run: pip install bandit"
```

```bash
# JavaScript/TypeScript
npm audit 2>/dev/null || echo "No package.json found"
```

### Step 3: Code Review — Injection Risks

Check for each category separately:

**SQL Injection:**
```bash
grep -rn "f\".*SELECT\|f\".*INSERT\|f\".*UPDATE\|f\".*DELETE\|\.format.*SELECT" --include="*.py" src/ 2>/dev/null
```

**NoSQL Injection:**
```bash
grep -rn "find(\|find_one(\|update_one(\|delete_one(" --include="*.py" src/ 2>/dev/null | grep -v "test_"
```

**Command Injection:**
```bash
grep -rn "os.system\|subprocess.call\|subprocess.Popen\|exec(\|eval(" --include="*.py" src/ 2>/dev/null
```

**Path Traversal:**
```bash
grep -rn "open(\|Path(" --include="*.py" src/ 2>/dev/null | grep -v "test_" | grep -v "__pycache__"
```

### Step 4: Auth Review

- [ ] Passwords hashed with Argon2id (not bcrypt, not MD5, not plain)
- [ ] JWT tokens have short expiry (access: 15-30min, refresh: 7-30 days)
- [ ] JWT secret is strong and from env var (not hardcoded)
- [ ] Protected routes check auth before processing
- [ ] IDOR prevented (users can only access their own resources)
- [ ] Rate limiting on auth endpoints (login, register, password reset)
- [ ] Account lockout after N failed attempts

### Step 5: Data Protection

- [ ] PII/PHI encrypted at field level (Fernet)
- [ ] Sensitive data not logged (check structlog config)
- [ ] CORS configured correctly (not `*` in production)
- [ ] HTTPS enforced (redirect HTTP → HTTPS)
- [ ] Secure cookie flags set (HttpOnly, Secure, SameSite=Lax)
- [ ] Content-Security-Policy headers set

### Step 6: Generate Report

Write results to `docs/security-audit.md`:

```markdown
# Security Audit Report

**Date:** [date]
**Auditor:** Claude Code (The Elixirs)
**Scope:** [Full audit / Auth only / Dependencies only]

## Summary

| Severity | Count | Fixed | Open |
|----------|-------|-------|------|
| Critical | 0 | 0 | 0 |
| High | 1 | 1 | 0 |
| Medium | 2 | 0 | 2 |
| Low | 1 | 0 | 1 |

## Findings

### [HIGH] Hardcoded JWT Secret in config.py
- **Location:** src/auth/config.py:12
- **Risk:** Attacker can forge valid JWT tokens
- **Fix:** Move to environment variable: `os.getenv("JWT_SECRET")`
- **Status:** FIXED

### [MEDIUM] CORS Allows Wildcard Origin
- **Location:** src/main.py:25
- **Risk:** Cross-origin requests from any domain
- **Fix:** Restrict to frontend origin in production
- **Status:** OPEN — acceptable for development

## Recommendations
1. [Priority action items]

## Next Audit
Scheduled: [date + 30 days]
```

## Edge Cases

- **No Python source** — Adjust grep patterns for the project's language.
- **Monorepo** — Audit backend and frontend separately. They have different risk profiles.
- **No git history** — Skip git log checks. Note it in the report.
- **Too many findings** — Prioritize: Critical → High → Medium → Low. Fix Critical/High immediately.
- **False positives** — grep-based checks will have false positives. Read the actual code before flagging.

## Output

- `docs/security-audit.md` — Full audit report with severity ratings
- Critical/high findings fixed immediately
- Medium/low findings documented with fix guidance
- Next audit date scheduled

## First-Run Setup

```bash
# Python security tools
pip install bandit pip-audit safety

# Optional: git secrets scanning
brew install trufflehog 2>/dev/null || echo "Install trufflehog for deep secrets scanning"
```
