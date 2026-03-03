-- ============================================================================
-- Company Mention Monitor — Database Migration
--
-- Implements: docs/data-schema.md
-- Phase: eXecute (ELIXIRS Phase 4), Step 1
-- ============================================================================

-- ── Table ─────────────────────────────────────────────────────────────────────

CREATE TABLE IF NOT EXISTS public.company_mentions (
    id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_name    TEXT NOT NULL,
    requestor       TEXT NOT NULL,
    status          TEXT NOT NULL DEFAULT 'Running'
                        CHECK (status IN ('Running', 'Completed', 'Failed')),
    mentions_output JSONB,
    error_message   TEXT,

    -- Bonus 2: Result quality metric (0-100)
    quality_score   INTEGER CHECK (quality_score >= 0 AND quality_score <= 100),
    quality_details JSONB,

    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ── Indexes ───────────────────────────────────────────────────────────────────

-- Composite index for duplicate detection (Bonus 1):
-- Supports: WHERE company_name = $1 AND status = 'Completed' AND updated_at >= $2
CREATE INDEX IF NOT EXISTS idx_company_mentions_company_status
    ON public.company_mentions (company_name, status, updated_at DESC);

-- Lookup by requestor
CREATE INDEX IF NOT EXISTS idx_company_mentions_requestor
    ON public.company_mentions (requestor);

-- Time-based queries
CREATE INDEX IF NOT EXISTS idx_company_mentions_updated_at
    ON public.company_mentions (updated_at DESC);

-- ── Auto-update updated_at ────────────────────────────────────────────────────

CREATE OR REPLACE FUNCTION public.handle_updated_at()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER on_company_mentions_update
    BEFORE UPDATE ON public.company_mentions
    FOR EACH ROW
    EXECUTE FUNCTION public.handle_updated_at();

-- ── Row Level Security ────────────────────────────────────────────────────────

ALTER TABLE public.company_mentions ENABLE ROW LEVEL SECURITY;

-- Service role full access (Edge Functions + n8n use service role key)
CREATE POLICY "Service role full access"
    ON public.company_mentions
    FOR ALL
    USING (true)
    WITH CHECK (true);

-- ── Realtime ──────────────────────────────────────────────────────────────────

ALTER PUBLICATION supabase_realtime ADD TABLE public.company_mentions;

-- ── Comments ──────────────────────────────────────────────────────────────────

COMMENT ON TABLE public.company_mentions IS
    'Stores company mention search results. Records start as Running, update to Completed or Failed.';

COMMENT ON COLUMN public.company_mentions.quality_score IS
    'Result quality metric (0-100). Measures source diversity, completeness, recency, and relevance.';

COMMENT ON COLUMN public.company_mentions.quality_details IS
    'Breakdown of quality score by dimension: sourceDiversity, completeness, recency, relevance.';
