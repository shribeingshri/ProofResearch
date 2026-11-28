-- Migration 20261006000008_exploration_milestones.sql
-- Enables exploration milestones rewarding documented effort & negative research results.

-- 1. Extend Milestones table for exploration attributes
ALTER TABLE public.milestones
    ADD COLUMN IF NOT EXISTS milestone_type TEXT NOT NULL DEFAULT 'DELIVERABLE', -- 'DELIVERABLE', 'EXPLORATION'
    ADD COLUMN IF NOT EXISTS research_question TEXT,
    ADD COLUMN IF NOT EXISTS hypothesis TEXT,
    ADD COLUMN IF NOT EXISTS experiments_expected JSONB DEFAULT '[]'::jsonb,
    ADD COLUMN IF NOT EXISTS expected_evidence JSONB DEFAULT '[]'::jsonb,
    ADD COLUMN IF NOT EXISTS documentation_criteria JSONB DEFAULT '[]'::jsonb,
    ADD COLUMN IF NOT EXISTS negative_results_acceptable BOOLEAN DEFAULT true;

-- 2. Create Exploration Submissions table
CREATE TABLE IF NOT EXISTS public.exploration_submissions (
    id TEXT PRIMARY KEY,
    project_id TEXT NOT NULL,
    milestone_id TEXT NOT NULL,
    contributor_id TEXT NOT NULL,
    research_question TEXT NOT NULL,
    hypothesis TEXT NOT NULL,
    methodology TEXT NOT NULL,
    experiments_performed TEXT NOT NULL,
    results_summary TEXT NOT NULL,
    research_outcome TEXT NOT NULL DEFAULT 'SUCCESS', -- 'SUCCESS', 'NEGATIVE_RESULT', 'INCONCLUSIVE'
    negative_findings TEXT,
    lessons_learned TEXT,
    limitations TEXT,
    recommended_next_step TEXT,
    review_status TEXT NOT NULL DEFAULT 'PENDING', -- 'PENDING', 'ACCEPTED', 'REJECTED'
    reviewed_by TEXT,
    reviewed_at TIMESTAMPTZ,
    reviewer_notes TEXT,
    ledger_entry_id TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_exploration_sub_lookup ON public.exploration_submissions(project_id, milestone_id, contributor_id);

ALTER TABLE public.exploration_submissions ENABLE ROW LEVEL SECURITY;

-- RLS Policies
CREATE POLICY "View exploration submissions" ON public.exploration_submissions
    FOR SELECT USING (
        EXISTS (SELECT 1 FROM public.project_members WHERE project_id = exploration_submissions.project_id AND user_id = auth.uid() AND status = 'ACTIVE') OR
        EXISTS (SELECT 1 FROM public.projects WHERE id = exploration_submissions.project_id AND created_by = auth.uid()) OR
        EXISTS (SELECT 1 FROM public.users WHERE id = auth.uid() AND role IN ('ADMIN', 'EXPERT'))
    );

CREATE POLICY "Active contributors insert exploration submissions" ON public.exploration_submissions
    FOR INSERT WITH CHECK (
        auth.uid() = contributor_id AND
        EXISTS (SELECT 1 FROM public.project_members WHERE project_id = exploration_submissions.project_id AND user_id = auth.uid() AND status = 'ACTIVE')
    );

CREATE POLICY "Sponsor or Mediator review exploration submissions" ON public.exploration_submissions
    FOR UPDATE USING (
        EXISTS (SELECT 1 FROM public.projects WHERE id = exploration_submissions.project_id AND created_by = auth.uid()) OR
        EXISTS (SELECT 1 FROM public.users WHERE id = auth.uid() AND role IN ('ADMIN', 'EXPERT'))
    );
