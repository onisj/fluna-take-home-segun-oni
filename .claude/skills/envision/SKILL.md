---
name: envision
description: Run the Envision phase of the ELIXIRS workflow. Define the problem, users, success metrics, and constraints before building anything. Use when starting a new project or feature.
argument-hint: [project-name or description]
allowed-tools: Read, Write, Edit, Bash, Grep, Glob
disable-model-invocation: true
---

# Envision — ELIXIRS Phase 1

ultrathink

## Goal

Define exactly what we're building before touching code. This phase produces an **App Brief** that becomes the source of truth for every decision that follows.

## Prerequisites

None — this is the first phase. Can be run anytime.

## Inputs

- `$ARGUMENTS` — Optional: project name or one-line description. If empty, ask the user.

## Process

### Step 0: Validate Preconditions

```bash
# Check if docs/app-brief.md already exists (skill is idempotent)
if [ -f docs/app-brief.md ]; then
    echo "⚠ docs/app-brief.md already exists. Will update it."
else
    echo "Starting fresh Envision phase."
    mkdir -p docs
fi
```

### Step 1: Read the Goal Reference

Read `goals/build_app.md` section "E — Envision" for the full checklist.

### Step 2: Gather Requirements

Ask the user these questions (skip any they've already answered or provided via `$ARGUMENTS`):

1. **What problem does this solve?** — One sentence. If you can't say it simply, you don't understand it.
2. **Who is this for?** — Specific user, not "everyone".
3. **What does success look like?** — Measurable outcome.
4. **What are the constraints?** — Budget, time, technical, compliance.
5. **What platforms?** — Web only? Web + mobile? API only?

### Step 3: Produce the App Brief

Write the brief to `docs/app-brief.md`:

```markdown
# App Brief — [Project Name]

**Created:** [date]
**Status:** Draft / Approved

## Definition
- **Problem:** [One sentence]
- **User:** [Who specifically]
- **Success:** [Measurable outcome]
- **Constraints:** [List]
- **Platforms:** [Web / Mobile / API / All]
- **Compliance:** [None / HIPAA / GDPR / Other]

## Key Features
1. [Feature — one sentence what it does]
2. [Feature]
3. [Feature]

## Out of Scope (for now)
- [What we're NOT building in v1]

## Open Questions
- [Anything still unclear]
```

### Step 4: Confirm with User

Present the brief and get explicit approval before proceeding. Update `Status: Approved` once confirmed.

## Example Output

A good app brief looks like this:

```
Problem: I can't see all my client metrics in one place.
User: Me (solo consultant).
Success: One dashboard showing revenue, hours, and pipeline — updated daily.
Constraints: Free tier only, ship in 2 days, no mobile needed.
Platforms: Web only.
Compliance: None.
```

A bad app brief looks like this:

```
Problem: Make a dashboard.          ← Too vague
User: Everyone.                     ← Not specific
Success: It works.                  ← Not measurable
```

## Edge Cases

- **User gives a one-liner** ("build me a todo app") — Still ask all 5 questions. Don't assume.
- **User changes mind mid-brief** — Update the brief, don't create a new one. Idempotent.
- **Multiple stakeholders** — Note all users in the User field, pick the primary one.
- **Compliance uncertainty** — Default to "None" but flag it. Better to discover HIPAA requirements now than in eXecute.

## Output

- `docs/app-brief.md` — Approved project brief
- Clear understanding of what we're building and why
- Ready to proceed to `/layout`

## First-Run Setup

No external dependencies needed. This skill only reads/writes markdown files.

If this is your first time using The Elixirs:
1. Make sure you're in the project root directory
2. CLAUDE.md should exist (copy from `~/Projects/the-elixirs-framework/REFERENCE.md` if not)
3. Run `/envision` to start — the rest of the workflow follows from here
