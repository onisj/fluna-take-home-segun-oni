---
name: project-setup
description: Initialize a new project using The Elixirs framework conventions. Sets up the monorepo structure, CLAUDE.md, Makefile, and environment. Use when starting any new project.
argument-hint: [project-name]
allowed-tools: Read, Write, Edit, Bash, Grep, Glob
disable-model-invocation: true
---

# Project Setup — The Elixirs

## Goal

Initialize a new project with The Elixirs framework structure, conventions, and tooling. Creates the full monorepo scaffold ready for development. Safe to re-run — skips existing files.

## Inputs

- `$ARGUMENTS` — Project name (required).
  - Example: `/project-setup my-saas-app`
  - Example: `/project-setup health-tracker`
  - If empty: ask for a project name before proceeding.

## Process

### Step 0: Validate Input

```bash
if [ -z "$0" ]; then
    echo "❌ Project name required. Usage: /project-setup my-project-name"
    exit 1
fi
```

Convert name: kebab-case for directories, snake_case for Python packages.

### Step 1: Ask What to Include

Before creating anything, ask the user:
- **Backend?** (Python/FastAPI) — almost always yes
- **Web frontend?** (Next.js) — yes/no
- **Mobile?** (React Native/Expo) — yes/no
- **AI/LLM features?** (LangGraph/LiteLLM) — yes/no

### Step 2: Create Directory Structure

```bash
PROJECT_NAME="$0"
PROJECT_SNAKE=$(echo "$PROJECT_NAME" | tr '-' '_')

mkdir -p "$PROJECT_NAME"
cd "$PROJECT_NAME"

# Core files
touch CLAUDE.md Makefile .env.example .gitignore

# Backend
mkdir -p "${PROJECT_SNAKE}_backend/src/${PROJECT_SNAKE}/{api/v1,auth,db/repositories,common,middleware,integrations}"
mkdir -p "${PROJECT_SNAKE}_backend/tests"
touch "${PROJECT_SNAKE}_backend/Dockerfile"
touch "${PROJECT_SNAKE}_backend/docker-compose.yml"
touch "${PROJECT_SNAKE}_backend/pyproject.toml"
touch "${PROJECT_SNAKE}_backend/src/${PROJECT_SNAKE}/__init__.py"
touch "${PROJECT_SNAKE}_backend/src/${PROJECT_SNAKE}/main.py"

# Frontend (if selected)
mkdir -p "${PROJECT_SNAKE}_web_frontend/src/{app,components,lib/{actions,common},context}"
mkdir -p "${PROJECT_SNAKE}_web_frontend/playwright"

# Mobile (if selected)
mkdir -p "${PROJECT_SNAKE}_mobile/app"
mkdir -p "${PROJECT_SNAKE}_mobile/src/{api,context,components}"

# Docs with spec templates
mkdir -p docs
cat > docs/api-contract.md << 'SPEC_EOF'
# API Contract — PROJECT_NAME

> Design all endpoints here BEFORE building routes. This is the source of truth.
> Created during /layout, implemented during /execute, validated during /inspect.

## Endpoints

| Endpoint | Method | Request Body | Response | Auth | Status Codes |
|----------|--------|-------------|----------|------|-------------|
| | | | | | |

## Request/Response Models

(Define Pydantic model shapes here)
SPEC_EOF

cat > docs/data-schema.md << 'SPEC_EOF'
# Data Schema — PROJECT_NAME

> Define all collections/tables here BEFORE building the database.
> Created during /layout, implemented during /execute.

## Collections/Tables

| Name | Fields | Notes |
|------|--------|-------|
| | | |

## Relationships

## Encrypted Fields (PII/PHI)

## Indexes

| Table | Index | Type | Notes |
|-------|-------|------|-------|
| | | | |
SPEC_EOF

# GitHub
mkdir -p .github/workflows

# Claude skills
mkdir -p .claude/skills

# Git init
git init
```

### Step 3: Write CLAUDE.md

Copy REFERENCE.md from The Elixirs framework and customize the project name:

```bash
cat ~/Projects/the-elixirs-framework/REFERENCE.md > CLAUDE.md
# Customize project name in header
```

### Step 4: Write Makefile

```makefile
.PHONY: help dev test lint clean

help: ## Show available commands
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "\033[36m%-20s\033[0m %s\n", $$1, $$2}'

dev: ## Start development servers
	@echo "Starting dev..."

test: ## Run all tests
	cd PROJECT_SNAKE_backend && python -m pytest tests/ -v

lint: ## Run linters
	cd PROJECT_SNAKE_backend && ruff check src/ && mypy src/

clean: ## Clean temp files
	find . -type d -name __pycache__ -exec rm -rf {} + 2>/dev/null; true
	find . -type d -name .pytest_cache -exec rm -rf {} + 2>/dev/null; true

# ── Phase 1: Database Schema ─────────
.PHONY: phase-1
phase-1: ## Database schema and indexes
	@echo "Phase 1: Not started"
```

### Step 5: Write .gitignore

```gitignore
# Environment
.env
.env.local
.env.production

# Python
*.pyc
__pycache__/
.pytest_cache/
*.egg-info/
dist/
.venv/

# Node
node_modules/
.next/
dist/

# Project
.tmp/
data/
*.db
.DS_Store

# IDE
.vscode/
.idea/
```

### Step 6: Write .env.example

```bash
# ── Database ─────────
MONGO_URI=mongodb://localhost:27017/PROJECT_NAME
DATABASE_URL=postgresql://user:pass@host/dbname

# ── Auth ─────────
JWT_SECRET=change-me-in-production
JWT_ALGORITHM=HS256
ACCESS_TOKEN_EXPIRE_MINUTES=30

# ── Optional ─────────
REDIS_URL=redis://localhost:6379
SENTRY_DSN=
OPENAI_API_KEY=
```

### Step 7: Copy Skills

```bash
cp -R ~/Projects/the-elixirs-framework/.claude/skills/ .claude/skills/
```

### Step 8: Confirm

Print the created structure:
```
✓ Project initialized: PROJECT_NAME

Structure:
  PROJECT_SNAKE_backend/    — FastAPI backend
  PROJECT_SNAKE_web_frontend/ — Next.js frontend
  .claude/skills/           — 11 ELIXIRS skills ready
  docs/                     — Spec templates ready (api-contract.md, data-schema.md)
  Makefile                  — Phase tracking

Next steps:
  1. cd PROJECT_NAME
  2. Run /envision to define what you're building
  3. Run /layout to design specs (data schema, API contract, frontend spec)
  4. Follow the ELIXIRS workflow: /envision → /layout → /integrate → /execute → /inspect → /release → /sustain
```

## Example Output

```
$ /project-setup health-tracker

✓ Project initialized: health-tracker

Structure:
  health_tracker_backend/        — FastAPI backend
  health_tracker_web_frontend/   — Next.js frontend
  health_tracker_mobile/         — React Native + Expo
  .claude/skills/                — 11 ELIXIRS skills ready
  docs/                          — Spec templates ready (run /envision next)
  Makefile                       — Phase tracking

Next steps:
  1. cd health-tracker
  2. Run /envision to define what you're building
```

## Edge Cases

- **Project directory already exists** — Ask before overwriting. If it has code, abort and warn.
- **No project name given** — Ask for one. Don't generate a random name.
- **Name has spaces** — Convert to kebab-case automatically: "My App" → "my-app".
- **Framework not at ~/Projects/the-elixirs-framework/** — Fall back to generating skills inline, or ask user for the framework path.
- **Git already initialized** — Skip `git init`, don't re-initialize.

## Output

- Full project scaffold created at `./$PROJECT_NAME/`
- CLAUDE.md with framework conventions
- Makefile with phase tracking
- .env.example with all required variables
- 11 skills copied and ready to use
- Git initialized
- Ready to run `/envision`

## First-Run Setup

Ensure The Elixirs framework exists:
```bash
ls ~/Projects/the-elixirs-framework/CLAUDE.md || echo "❌ Framework not found. Clone or copy The Elixirs to ~/Projects/the-elixirs-framework/"
```

Required tools:
```bash
# Minimum
git --version
python3 --version
node --version

# Recommended
pip install ruff mypy
npm i -g vercel
```
