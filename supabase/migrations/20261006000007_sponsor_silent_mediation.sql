-- Migration 20261006000007_sponsor_silent_mediation.sql
-- Enables sponsor-silent acceptance window and mediation workflows.

-- 1. Extend Charters table for acceptance timeout settings
ALTER TABLE public.charters
    ADD COLUMN IF NOT EXISTS acceptance_timeout_hours INT NOT NULL DEFAULT 48,
    ADD COLUMN IF NOT EXISTS acceptance_timeout_policy TEXT NOT NULL DEFAULT 'MEDIATOR';

-- 2. Extend Milestones table for acceptance window tracking
ALTER TABLE public.milestones
    ADD COLUMN IF NOT EXISTS acceptance_started_at TIMESTAMPTZ,
    ADD COLUMN IF NOT EXISTS acceptance_deadline TIMESTAMPTZ,
    ADD COLUMN IF NOT EXISTS acceptance_timeout_policy TEXT DEFAULT 'MEDIATOR',
    ADD COLUMN IF NOT EXISTS timeout_processed_at TIMESTAMPTZ,
    ADD COLUMN IF NOT EXISTS mediation_case_id TEXT;

-- 3. Create Mediation Cases table
CREATE TABLE IF NOT EXISTS public.mediation_cases (
    id TEXT PRIMARY KEY,
    project_id TEXT NOT NULL,
    milestone_id TEXT NOT NULL,
    sponsor_id TEXT NOT NULL,
    policy TEXT NOT NULL DEFAULT 'MEDIATOR',
    reason TEXT NOT NULL DEFAULT 'SPONSOR_UNRESPONSIVE',
    status TEXT NOT NULL DEFAULT 'PENDING', -- 'PENDING', 'RESOLVED_ACCEPTED', 'RESOLVED_REJECTED'
    mediator_id TEXT,
    mediator_decision TEXT, -- 'ACCEPT', 'REJECT'
    mediator_notes TEXT,
    escrow_amount NUMERIC(12,2) NOT NULL DEFAULT 0.00,
    ledger_entry_id TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    resolved_at TIMESTAMPTZ,
    CONSTRAINT unique_milestone_mediation UNIQUE (milestone_id)
);

CREATE INDEX IF NOT EXISTS idx_mediation_cases_lookup ON public.mediation_cases(project_id, milestone_id, status);

ALTER TABLE public.mediation_cases ENABLE ROW LEVEL SECURITY;

-- RLS Policies
CREATE POLICY "View mediation cases" ON public.mediation_cases
    FOR SELECT USING (
        EXISTS (SELECT 1 FROM public.project_members WHERE project_id = mediation_cases.project_id AND user_id = auth.uid() AND status = 'ACTIVE') OR
        EXISTS (SELECT 1 FROM public.projects WHERE id = mediation_cases.project_id AND created_by = auth.uid()) OR
        EXISTS (SELECT 1 FROM public.users WHERE id = auth.uid() AND role IN ('ADMIN', 'EXPERT'))
    );

CREATE POLICY "Mediators and Admins insert or update mediation cases" ON public.mediation_cases
    FOR ALL USING (
        EXISTS (SELECT 1 FROM public.users WHERE id = auth.uid() AND role IN ('ADMIN', 'EXPERT')) OR
        EXISTS (SELECT 1 FROM public.projects WHERE id = mediation_cases.project_id AND created_by = auth.uid())
    );
