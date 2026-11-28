-- Migration 20261006000006_student_exit_corner_case.sql
-- Enables audited student voluntary exit corner case:
-- Credit kept, pro-rata share, active access revoked.

CREATE TABLE IF NOT EXISTS public.project_member_exits (
    id TEXT PRIMARY KEY,
    project_id TEXT NOT NULL,
    user_id TEXT NOT NULL,
    charter_version TEXT NOT NULL DEFAULT 'v1.0',
    reason TEXT NOT NULL DEFAULT 'VOLUNTARY_EXIT',
    accepted_contributions_count INT NOT NULL DEFAULT 0,
    accepted_contribution_score NUMERIC(10,2) NOT NULL DEFAULT 0.00,
    pro_rata_share NUMERIC(10,6) NOT NULL DEFAULT 0.000000,
    reward_amount NUMERIC(12,2) NOT NULL DEFAULT 0.00,
    reward_status TEXT NOT NULL DEFAULT 'PENDING_ESCROW_RELEASE',
    access_revoked BOOLEAN NOT NULL DEFAULT true,
    ledger_entry_id TEXT,
    exited_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT unique_project_user_exit UNIQUE (project_id, user_id)
);

CREATE INDEX IF NOT EXISTS idx_project_member_exits_lookup ON public.project_member_exits(project_id, user_id);

ALTER TABLE public.project_member_exits ENABLE ROW LEVEL SECURITY;

-- RLS Policies
CREATE POLICY "View member exits" ON public.project_member_exits
    FOR SELECT USING (
        user_id = auth.uid() OR
        EXISTS (SELECT 1 FROM public.projects WHERE id = project_id AND created_by = auth.uid()) OR
        EXISTS (SELECT 1 FROM public.users WHERE id = auth.uid() AND role IN ('ADMIN', 'EXPERT'))
    );

CREATE POLICY "Active member insert exit" ON public.project_member_exits
    FOR INSERT WITH CHECK (
        user_id = auth.uid() OR
        EXISTS (SELECT 1 FROM public.users WHERE id = auth.uid() AND role = 'ADMIN')
    );
