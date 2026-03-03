# ── Company Mention Monitor — Phase-Driven Makefile ────────────────────────────
# Follows The Elixirs ELIXIRS workflow.

.PHONY: help phase-1 phase-2 phase-3 deploy dev-n8n test clean

help: ## Show available targets
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | sort | \
		awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-18s\033[0m %s\n", $$1, $$2}'

# ── ELIXIRS Phase Tracking ─────────────────────────────────────────────────────

phase-1: ## Phase 1: Database schema (migration SQL)
	@echo "Phase 1: DONE — migrations/001_create_company_mentions.sql"

phase-2: ## Phase 2: Edge Function (Supabase)
	@echo "Phase 2: DONE — supabase/functions/submit-company-mention/index.ts"

phase-3: ## Phase 3: n8n Workflow
	@echo "Phase 3: DONE — company-mention-monitor.json"

# ── Development ────────────────────────────────────────────────────────────────

dev-n8n: ## Start n8n locally
	npx n8n

dev-functions: ## Serve Edge Functions locally
	supabase functions serve submit-company-mention --no-verify-jwt

# ── Deployment ─────────────────────────────────────────────────────────────────

deploy-db: ## Run database migration
	@echo "Paste migrations/001_create_company_mentions.sql into Supabase SQL Editor"

deploy-secrets: ## Set Edge Function secrets
	@test -n "$(N8N_WEBHOOK_URL)" || (echo "Error: N8N_WEBHOOK_URL not set" && exit 1)
	@test -n "$(GEMINI_API_KEY)" || (echo "Error: GEMINI_API_KEY not set" && exit 1)
	supabase secrets set N8N_WEBHOOK_URL="$(N8N_WEBHOOK_URL)" GEMINI_API_KEY="$(GEMINI_API_KEY)"

deploy-function: ## Deploy Edge Function
	supabase functions deploy submit-company-mention --no-verify-jwt

deploy: deploy-secrets deploy-function ## Deploy secrets + function

# ── Testing ────────────────────────────────────────────────────────────────────

test: ## End-to-end test (requires SUPABASE_URL and SUPABASE_ANON_KEY)
	@test -n "$(SUPABASE_URL)" || (echo "Error: SUPABASE_URL not set" && exit 1)
	@test -n "$(SUPABASE_ANON_KEY)" || (echo "Error: SUPABASE_ANON_KEY not set" && exit 1)
	@curl -s -X POST "$(SUPABASE_URL)/functions/v1/submit-company-mention" \
		-H "Content-Type: application/json" \
		-H "Authorization: Bearer $(SUPABASE_ANON_KEY)" \
		-d '{"companyName":"Northvolt","requestor":"test@fluna.co"}' | python3 -m json.tool

# ── Cleanup ────────────────────────────────────────────────────────────────────

clean: ## Remove temporary files
	rm -rf node_modules/ supabase/.temp/
