---
name: release
description: Run the Release phase of the ELIXIRS workflow. Deploy the application with monitoring and observability in place. Use after Inspect is complete.
allowed-tools: Read, Write, Edit, Bash, Grep, Glob
disable-model-invocation: true
---

# Release — ELIXIRS Phase 6

## Goal

Ship with confidence. Deploy with monitoring in place. Never deploy blind.

## Prerequisites

**Requires:** `/inspect` must be complete. `docs/test-report.md` should say "READY TO SHIP".

```bash
# Validate prerequisites
if [ ! -f docs/test-report.md ]; then
    echo "❌ No test report found. Run /inspect first."
    exit 1
fi
echo "✓ Test report found. Proceeding with release."
```

## Dynamic Context

Current state:

!`git branch --show-current 2>/dev/null || echo "Not a git repo"`
!`git status --short 2>/dev/null | head -10`
!`cat docs/test-report.md 2>/dev/null | grep "Recommendation" | head -1`

## Process

### Step 1: Pre-Deploy Checklist

Run each check separately:

```bash
# Tests passing?
cd project_backend && python -m pytest tests/ -q
```

```bash
# Docker builds?
docker-compose build 2>&1 | tail -5
```

```bash
# No secrets in codebase?
grep -rn "sk-\|password=" --include="*.py" --include="*.ts" src/ 2>/dev/null | grep -v test | grep -v ".env" || echo "✓ No hardcoded secrets found"
```

Full checklist:
- [ ] All tests passing (`make test`)
- [ ] `.env.example` updated with all required variables
- [ ] Docker builds successfully
- [ ] No secrets in codebase
- [ ] README/docs updated
- [ ] Database migrations ready

### Step 2: Observability Setup

- [ ] Sentry configured (error tracking)
- [ ] Structured logging active (structlog → JSON in prod)
- [ ] Health check endpoint exists (`/health`)
- [ ] Prometheus metrics exposed (if applicable)
- [ ] OpenTelemetry traces configured (if applicable)

### Step 3: Deploy

**Backend:**
```bash
docker-compose -f docker-compose.prod.yml build
# Push to cloud provider (Railway / Fly / Render / AWS)
```

**Frontend:**
```bash
cd project_web_frontend && vercel --prod
```

**Mobile:**
```bash
cd project_mobile && eas build --platform all --profile production
eas submit --platform all
```

**Database:**
- Neon: already hosted, verify connection string in prod env
- MongoDB Atlas: verify cluster and connection

**Environment variables:**
- Set all production env vars in hosting platform
- Verify they match `.env.example`

### Step 4: Post-Deploy Verification

```bash
# Health check
curl -s https://your-api.com/health | python3 -m json.tool

# Auth flow
curl -s -X POST https://your-api.com/v1/auth/login \
  -H "Content-Type: application/json" \
  -d '{"email":"test@test.com","password":"test"}' \
  | python3 -m json.tool
```

- [ ] Production endpoints responding (200 on /health)
- [ ] Auth flow works in production
- [ ] Monitoring receiving data (check Sentry dashboard)
- [ ] No errors in first 5 minutes

### Step 5: Rollback Plan

If deployment fails:
```bash
# Revert to previous version
docker-compose -f docker-compose.prod.yml down
docker-compose -f docker-compose.prod.yml up -d --build  # previous image

# Or use Vercel rollback
vercel rollback

# Or use git
git revert HEAD && git push
```

Document the rollback plan in `docs/runbook.md` for future reference.

## Edge Cases

- **First deploy ever** — No rollback target exists. Deploy to staging first if possible.
- **Database migration needed** — Run migrations BEFORE deploying new code. Never the other way around.
- **Mobile app store review** — Apple review takes 1-3 days. Submit early, deploy backend first.
- **Environment variable mismatch** — Diff `.env.example` against hosting platform's env vars. Missing vars = runtime crashes.
- **DNS not propagated** — New domains take up to 48h. Use direct URL for initial verification.

## Output

- Application deployed and accessible
- Monitoring active and receiving data
- Post-deploy verification complete
- Rollback plan documented
- Ready to proceed to `/sustain`

## First-Run Setup

Ensure deployment tools are available:
```bash
# Docker
docker --version && docker-compose --version

# Vercel (frontend)
npx vercel --version || npm i -g vercel

# EAS (mobile)
npx eas --version || npm i -g eas-cli

# Sentry (monitoring)
npx sentry-cli --version || npm i -g @sentry/cli
```
