---
name: sustain
description: Run the Sustain phase of the ELIXIRS workflow. Monitor production, iterate on feedback, maintain dependencies, optimize performance, and document lessons learned. Use after Release.
allowed-tools: Read, Write, Edit, Bash, Grep, Glob
disable-model-invocation: true
---

# Sustain — ELIXIRS Phase 7

## Goal

Keep it alive, make it better. This is where most projects die — they ship and nobody maintains them. Sustain closes the loop back to Envision.

## Prerequisites

**Requires:** `/release` must be complete. Application must be deployed and running.

## Dynamic Context

Current project health:

!`cat docs/test-report.md 2>/dev/null | head -5`
!`git log --oneline -5 2>/dev/null`

## Process

### Step 1: Monitor Production

- [ ] Sentry receiving errors (and you're reviewing them)
- [ ] Structured logs accessible and searchable
- [ ] Prometheus metrics/dashboards active (if applicable)
- [ ] Uptime monitoring in place
- [ ] Alerting configured for critical failures

```bash
# Check recent Sentry errors
sentry-cli issues list --project your-project 2>/dev/null || echo "Sentry CLI not configured"
```

```bash
# Check app health
curl -s https://your-api.com/health | python3 -m json.tool
```

### Step 2: Iterate Based on Feedback

- [ ] User feedback channel exists (in-app, support, analytics)
- [ ] Feature requests tracked and prioritized
- [ ] Bug reports triaged within 24-48 hours
- [ ] Usage analytics reviewed regularly
- [ ] Success metrics from Envision measured against reality

Compare actual results against `docs/app-brief.md` success metrics.

### Step 2b: Spec Drift Detection

Check if the code has diverged from the specs since the last release:

```bash
# Check when specs were last modified vs code
echo "=== Spec Freshness ==="
for f in docs/api-contract.md docs/data-schema.md; do
    if [ -f "$f" ]; then
        mod=$(stat -f "%Sm" -t "%Y-%m-%d" "$f" 2>/dev/null || stat -c "%y" "$f" 2>/dev/null | cut -d' ' -f1)
        echo "  $f — last modified: $mod"
    fi
done
```

```bash
# Check for undocumented routes (spec drift)
echo "=== Undocumented Routes Check ==="
grep -rn "@router\.\(get\|post\|put\|patch\|delete\)" --include="*.py" */src/ 2>/dev/null | wc -l | xargs -I{} echo "Routes in code: {}"
grep -c "|" docs/api-contract.md 2>/dev/null | xargs -I{} echo "Endpoints in spec: {}"
```

- [ ] Run `/validate-specs` to get full drift report
- [ ] Run schemathesis as a regression test: `schemathesis run http://localhost:8000/openapi.json`
- [ ] Update any specs that have fallen behind the code
- [ ] Flag undocumented endpoints — they need to be added to `docs/api-contract.md`

### Step 3: Maintain

- [ ] Dependencies updated (security patches prioritized)
- [ ] Database health monitored (indexes, slow queries, disk usage)
- [ ] SSL certificates and API keys rotated before expiry
- [ ] Backups verified and tested
- [ ] CI/CD pipeline maintained and passing

```bash
# Python dependency audit
cd project_backend && pip-audit
```

```bash
# JavaScript dependency audit
cd project_web_frontend && npm audit
```

### Step 4: Optimize

- [ ] Slow queries identified and tuned
- [ ] API response times within acceptable thresholds (<200ms p95)
- [ ] Cost monitored (hosting, API usage, database)
- [ ] Performance bottlenecks profiled and addressed
- [ ] Load testing run periodically

### Step 5: Document Lessons Learned

Write findings to `docs/lessons-learned.md`:

```markdown
# Lessons Learned — [Project Name]

**Date:** [date]

## What Worked
- [Pattern/decision that paid off and why]
- [Technology choice that proved right]

## What Didn't
- [Decision that caused problems]
- [What we did about it]
- [How to avoid it next time]

## Guardrails Added
- [New rule for future projects]

## Metrics vs Goals
| Metric (from Envision) | Target | Actual | Notes |
|------------------------|--------|--------|-------|
| [Success metric 1] | [X] | [Y] | [Context] |
```

Update The Elixirs framework guardrails in CLAUDE.md if lessons are universal.

## Edge Cases

- **No errors in Sentry** — Good, but verify it's actually configured. No errors ≠ no bugs if monitoring is broken.
- **Dependencies have breaking updates** — Pin major versions. Only update minors/patches automatically.
- **Success metrics not being met** — Loop back to `/envision`. Redefine the problem or pivot.
- **Cost exceeding budget** — Profile API usage, database queries, and hosting. Optimize the biggest cost driver first.
- **Team growing** — Document everything in docs/. The system should work for new team members without tribal knowledge.

## Output

- Living system that improves over time
- `docs/lessons-learned.md` — Retrospective documented
- Lessons fed back into The Elixirs framework
- Success metrics from Envision validated or revised
- Feeds back to `/envision` for the next iteration

## First-Run Setup

```bash
# Sentry CLI (for error monitoring)
npm i -g @sentry/cli && sentry-cli login

# Monitoring tools
pip install py-spy  # Python profiling
```
