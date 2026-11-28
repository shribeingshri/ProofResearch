-- Supabase Migration: 20261006000000_frozen_schema.sql
-- ProofResearch Frozen Database Schema & Security Policies

CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- 1. USERS / PROFILES TABLE
CREATE TABLE IF NOT EXISTS public.users (
    id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    email VARCHAR(255) UNIQUE NOT NULL,
    full_name VARCHAR(255) NOT NULL,
    role VARCHAR(50) NOT NULL CHECK (role IN ('SPONSOR', 'EXPERT', 'STUDENT', 'ADMIN')),
    institution VARCHAR(255),
    avatar_url TEXT,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Trigger for auth.users signup sync
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
    INSERT INTO public.users (id, email, full_name, role, institution, avatar_url)
    VALUES (
        NEW.id,
        NEW.email,
        COALESCE(NEW.raw_user_meta_data->>'full_name', NEW.email),
        COALESCE(NEW.raw_user_meta_data->>'role', 'STUDENT'),
        COALESCE(NEW.raw_user_meta_data->>'institution', 'Independent Researcher'),
        COALESCE(NEW.raw_user_meta_data->>'avatar_url', '')
    )
    ON CONFLICT (id) DO UPDATE SET
        email = EXCLUDED.email,
        full_name = EXCLUDED.full_name,
        updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
    AFTER INSERT ON auth.users
    FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- 2. PROJECTS TABLE
CREATE TABLE IF NOT EXISTS public.projects (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    title VARCHAR(255) NOT NULL,
    public_summary TEXT NOT NULL,
    engagement_model VARCHAR(50) NOT NULL CHECK (engagement_model IN ('FUNDED', 'KNOWLEDGE_SHARING')),
    budget NUMERIC(12, 2) DEFAULT 0.00 CHECK (budget >= 0),
    currency VARCHAR(10) DEFAULT 'INR',
    status VARCHAR(50) DEFAULT 'OPEN' CHECK (status IN ('DRAFT', 'OPEN', 'IN_PROGRESS', 'COMPLETED')),
    created_by UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    confidentiality_level VARCHAR(50) DEFAULT 'HIGH' CHECK (confidentiality_level IN ('PUBLIC', 'MEDIUM', 'HIGH')),
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- 2B. PROJECT CONFIDENTIAL TABLE
CREATE TABLE IF NOT EXISTS public.project_confidential (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    project_id UUID UNIQUE NOT NULL REFERENCES public.projects(id) ON DELETE CASCADE,
    confidential_brief TEXT NOT NULL,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- 3. PROJECT MEMBERS TABLE
CREATE TABLE IF NOT EXISTS public.project_members (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    project_id UUID NOT NULL REFERENCES public.projects(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    role VARCHAR(50) NOT NULL CHECK (role IN ('SPONSOR', 'EXPERT', 'STUDENT', 'ADMIN')),
    status VARCHAR(50) NOT NULL DEFAULT 'ACTIVE' CHECK (status IN ('PENDING', 'ACTIVE', 'LEFT', 'REMOVED')),
    joined_at TIMESTAMPTZ DEFAULT NOW(),
    UNIQUE(project_id, user_id)
);

-- 4. CHARTERS TABLE
CREATE TABLE IF NOT EXISTS public.charters (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    project_id UUID NOT NULL REFERENCES public.projects(id) ON DELETE CASCADE,
    version VARCHAR(20) NOT NULL DEFAULT 'v1.0',
    status VARCHAR(50) NOT NULL DEFAULT 'ACTIVE' CHECK (status IN ('DRAFT', 'ACTIVE', 'SUPERSEDED')),
    engagement_model VARCHAR(50) NOT NULL,
    reward_terms JSONB NOT NULL DEFAULT '{}'::jsonb,
    scope TEXT NOT NULL,
    deliverables TEXT[] DEFAULT '{}',
    acceptance_criteria TEXT NOT NULL,
    ip_terms TEXT NOT NULL,
    publication_terms TEXT NOT NULL,
    confidentiality_terms TEXT NOT NULL,
    credit_terms TEXT NOT NULL,
    exit_terms TEXT NOT NULL,
    dispute_terms TEXT NOT NULL,
    commercialisation_terms TEXT NOT NULL,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    UNIQUE(project_id, version)
);

-- 5. CHARTER ACCEPTANCES TABLE
CREATE TABLE IF NOT EXISTS public.charter_acceptances (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    charter_id UUID NOT NULL REFERENCES public.charters(id) ON DELETE CASCADE,
    project_id UUID NOT NULL REFERENCES public.projects(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    accepted_at TIMESTAMPTZ DEFAULT NOW(),
    acceptance_hash VARCHAR(64) NOT NULL,
    UNIQUE(charter_id, user_id)
);

-- 6. MILESTONES TABLE
CREATE TABLE IF NOT EXISTS public.milestones (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    project_id UUID NOT NULL REFERENCES public.projects(id) ON DELETE CASCADE,
    title VARCHAR(255) NOT NULL,
    description TEXT NOT NULL,
    required_skills TEXT[] DEFAULT '{}',
    deliverables TEXT[] DEFAULT '{}',
    acceptance_criteria TEXT NOT NULL,
    budget NUMERIC(12, 2) DEFAULT 0.00 CHECK (budget >= 0),
    status VARCHAR(50) DEFAULT 'PENDING_HUMAN_APPROVAL' CHECK (status IN ('PENDING_HUMAN_APPROVAL', 'ACTIVE', 'SUBMITTED', 'ACCEPTED')),
    ai_generated BOOLEAN DEFAULT FALSE,
    human_approved BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- 7. AI ACTIONS TABLE
CREATE TABLE IF NOT EXISTS public.ai_actions (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    project_id UUID NOT NULL REFERENCES public.projects(id) ON DELETE CASCADE,
    human_owner_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    action_type VARCHAR(100) NOT NULL,
    input_reference TEXT,
    output_reference TEXT,
    tools_used TEXT[] DEFAULT '{}',
    data_scope TEXT NOT NULL,
    approval_required BOOLEAN DEFAULT TRUE,
    approved_by UUID REFERENCES public.users(id),
    approved_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 8. CONTRIBUTIONS TABLE
CREATE TABLE IF NOT EXISTS public.contributions (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    project_id UUID NOT NULL REFERENCES public.projects(id) ON DELETE CASCADE,
    milestone_id UUID NOT NULL REFERENCES public.milestones(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    type VARCHAR(50) NOT NULL CHECK (type IN ('DATASET', 'CODE', 'ANALYSIS', 'REPORT', 'REVIEW')),
    description TEXT NOT NULL,
    ai_assisted BOOLEAN DEFAULT FALSE,
    ai_action_id UUID REFERENCES public.ai_actions(id),
    impact_score NUMERIC(4, 2) DEFAULT 5.00 CHECK (impact_score >= 1.00 AND impact_score <= 10.00),
    review_status VARCHAR(50) DEFAULT 'PENDING' CHECK (review_status IN ('PENDING', 'APPROVED', 'FLAGGED', 'REJECTED')),
    reviewer_id UUID REFERENCES public.users(id),
    artifact_hash VARCHAR(64) NOT NULL,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 9. EVIDENCE ITEMS TABLE
CREATE TABLE IF NOT EXISTS public.evidence_items (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    project_id UUID NOT NULL REFERENCES public.projects(id) ON DELETE CASCADE,
    contribution_id UUID NOT NULL REFERENCES public.contributions(id) ON DELETE CASCADE,
    title VARCHAR(255) NOT NULL,
    description TEXT NOT NULL,
    source_type VARCHAR(50) NOT NULL CHECK (source_type IN ('FILE', 'GIT', 'DATASET', 'URL')),
    source_reference TEXT NOT NULL,
    content_hash VARCHAR(64) NOT NULL,
    created_by UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 10. SUBMISSIONS & REVIEWS TABLES
CREATE TABLE IF NOT EXISTS public.submissions (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    project_id UUID NOT NULL REFERENCES public.projects(id) ON DELETE CASCADE,
    milestone_id UUID NOT NULL REFERENCES public.milestones(id) ON DELETE CASCADE,
    submitted_by UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    title VARCHAR(255) NOT NULL,
    content TEXT NOT NULL,
    content_hash VARCHAR(64) NOT NULL,
    similarity_score NUMERIC(5, 2) DEFAULT 0.00,
    integrity_status VARCHAR(50) DEFAULT 'CLEAN' CHECK (integrity_status IN ('CLEAN', 'REQUIRES_HUMAN_REVIEW', 'REJECTED')),
    created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.reviews (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    submission_id UUID NOT NULL REFERENCES public.submissions(id) ON DELETE CASCADE,
    reviewer_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    decision VARCHAR(50) NOT NULL CHECK (decision IN ('APPROVED', 'REJECTED', 'REVISION_REQUIRED')),
    reason TEXT NOT NULL,
    reviewed_at TIMESTAMPTZ DEFAULT NOW()
);

-- 11. ESCROW ACCOUNTS
CREATE TABLE IF NOT EXISTS public.escrow_accounts (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    project_id UUID NOT NULL REFERENCES public.projects(id) ON DELETE CASCADE,
    milestone_id UUID NOT NULL REFERENCES public.milestones(id) ON DELETE CASCADE,
    amount NUMERIC(12, 2) NOT NULL CHECK (amount >= 0),
    currency VARCHAR(10) DEFAULT 'INR',
    status VARCHAR(50) DEFAULT 'LOCKED_IN_ESCROW' CHECK (status IN ('LOCKED_IN_ESCROW', 'RELEASED', 'REFUNDED')),
    funded_at TIMESTAMPTZ DEFAULT NOW(),
    released_at TIMESTAMPTZ
);

-- 12. REWARD ALLOCATIONS TABLE
CREATE TABLE IF NOT EXISTS public.reward_allocations (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    project_id UUID NOT NULL REFERENCES public.projects(id) ON DELETE CASCADE,
    milestone_id UUID NOT NULL REFERENCES public.milestones(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    role VARCHAR(50) NOT NULL,
    base_share NUMERIC(12, 2) NOT NULL CHECK (base_share >= 0),
    contribution_weight NUMERIC(7, 6) NOT NULL CHECK (contribution_weight >= 0 AND contribution_weight <= 1),
    final_amount NUMERIC(12, 2) NOT NULL CHECK (final_amount >= 0),
    reward_type VARCHAR(50) DEFAULT 'MONETARY' CHECK (reward_type IN ('MONETARY', 'CREDENTIAL')),
    explanation TEXT NOT NULL,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 13. CANDIDATE PROFILES & MATCHING RESULTS
CREATE TABLE IF NOT EXISTS public.candidate_profiles (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID UNIQUE NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    skills TEXT[] DEFAULT '{}',
    experience_score NUMERIC(5, 2) DEFAULT 80.00,
    availability_score NUMERIC(5, 2) DEFAULT 100.00,
    research_interest TEXT DEFAULT '',
    verification_level VARCHAR(50) DEFAULT 'VERIFIED'
);

CREATE TABLE IF NOT EXISTS public.matching_results (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    project_id UUID NOT NULL REFERENCES public.projects(id) ON DELETE CASCADE,
    candidate_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    skill_score NUMERIC(5, 2) NOT NULL,
    experience_score NUMERIC(5, 2) NOT NULL,
    availability_score NUMERIC(5, 2) NOT NULL,
    interest_score NUMERIC(5, 2) NOT NULL,
    match_score NUMERIC(5, 2) NOT NULL,
    explanation TEXT NOT NULL,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 14. CREDENTIALS TABLE
CREATE TABLE IF NOT EXISTS public.credentials (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    project_id UUID NOT NULL REFERENCES public.projects(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    credential_type VARCHAR(50) NOT NULL CHECK (credential_type IN ('CO_AUTHORSHIP', 'CERTIFICATE', 'REPUTATION_BADGE', 'RECOMMENDATION')),
    title VARCHAR(255) NOT NULL,
    description TEXT NOT NULL,
    issued_at TIMESTAMPTZ DEFAULT NOW()
);

-- 15. DISPUTES TABLE
CREATE TABLE IF NOT EXISTS public.disputes (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    project_id UUID NOT NULL REFERENCES public.projects(id) ON DELETE CASCADE,
    raised_by UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    against_user UUID REFERENCES public.users(id),
    reason TEXT NOT NULL,
    status VARCHAR(50) DEFAULT 'OPEN' CHECK (status IN ('OPEN', 'UNDER_REVIEW', 'RESOLVED')),
    resolution TEXT,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    resolved_at TIMESTAMPTZ
);

-- 16. TAMPER-EVIDENT LEDGER TABLE
CREATE TABLE IF NOT EXISTS public.ledger_entries (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    project_id UUID NOT NULL REFERENCES public.projects(id) ON DELETE CASCADE,
    sequence_number BIGINT NOT NULL,
    actor_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    action VARCHAR(100) NOT NULL,
    entity_type VARCHAR(100) NOT NULL,
    entity_id UUID NOT NULL,
    payload JSONB NOT NULL,
    previous_hash VARCHAR(64) NOT NULL,
    current_hash VARCHAR(64) NOT NULL,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    CONSTRAINT unique_project_sequence UNIQUE(project_id, sequence_number)
);

-- INDEXES
CREATE INDEX IF NOT EXISTS idx_projects_created_by ON public.projects(created_by);
CREATE INDEX IF NOT EXISTS idx_project_confidential_project ON public.project_confidential(project_id);
CREATE INDEX IF NOT EXISTS idx_project_members_active ON public.project_members(project_id, user_id, status);
CREATE INDEX IF NOT EXISTS idx_charter_acceptances_user ON public.charter_acceptances(user_id, charter_id);
CREATE INDEX IF NOT EXISTS idx_contributions_project ON public.contributions(project_id);
CREATE INDEX IF NOT EXISTS idx_ledger_project_seq ON public.ledger_entries(project_id, sequence_number ASC);

-- SERVER-AUTHORITATIVE LEDGER APPEND RPC
CREATE OR REPLACE FUNCTION public.append_ledger_entry(
    p_project_id UUID,
    p_actor_id UUID,
    p_action VARCHAR,
    p_entity_type VARCHAR,
    p_entity_id UUID,
    p_payload JSONB
) RETURNS public.ledger_entries AS $$
DECLARE
    v_next_seq BIGINT;
    v_prev_hash VARCHAR(64);
    v_created_at TIMESTAMPTZ;
    v_hash_input TEXT;
    v_current_hash VARCHAR(64);
    v_new_entry public.ledger_entries;
BEGIN
    PERFORM pg_advisory_xact_lock(hashtext(p_project_id::text));

    SELECT COALESCE(MAX(sequence_number), 0) + 1 INTO v_next_seq
    FROM public.ledger_entries
    WHERE project_id = p_project_id;

    IF v_next_seq = 1 THEN
        v_prev_hash := 'GENESIS_PROOF_RESEARCH_2026';
    ELSE
        SELECT current_hash INTO v_prev_hash
        FROM public.ledger_entries
        WHERE project_id = p_project_id AND sequence_number = v_next_seq - 1;
    END IF;

    v_created_at := NOW();

    v_hash_input := v_prev_hash ||
                    p_actor_id::text ||
                    p_action ||
                    p_entity_type ||
                    p_entity_id::text ||
                    p_payload::text ||
                    to_char(v_created_at AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.MS"Z"');

    v_current_hash := encode(digest(v_hash_input, 'sha256'), 'hex');

    INSERT INTO public.ledger_entries (
        project_id, sequence_number, actor_id, action, entity_type, entity_id, payload, previous_hash, current_hash, created_at
    ) VALUES (
        p_project_id, v_next_seq, p_actor_id, p_action, p_entity_type, p_entity_id, p_payload, v_prev_hash, v_current_hash, v_created_at
    ) RETURNING * INTO v_new_entry;

    RETURN v_new_entry;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- ISOLATED DEMO TAMPER RPC (Admin Only for Hackathon Demo)
CREATE OR REPLACE FUNCTION public.demo_tamper_ledger_entry(
    p_ledger_id UUID,
    p_mutated_payload JSONB
) RETURNS public.ledger_entries AS $$
DECLARE
    v_caller_role VARCHAR(50);
    v_entry public.ledger_entries;
BEGIN
    SELECT role INTO v_caller_role FROM public.users WHERE id = auth.uid();
    IF v_caller_role IS NULL OR v_caller_role != 'ADMIN' THEN
        RAISE EXCEPTION 'Unauthorized: Only platform ADMIN can execute demo tamper tests.';
    END IF;

    UPDATE public.ledger_entries
    SET payload = p_mutated_payload
    WHERE id = p_ledger_id
    RETURNING * INTO v_entry;

    RETURN v_entry;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- ENABLE RLS
ALTER TABLE public.users ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.projects ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.project_confidential ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.project_members ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.charters ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.charter_acceptances ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.milestones ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ai_actions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.contributions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.evidence_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.submissions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.reviews ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.escrow_accounts ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.reward_allocations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.candidate_profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.matching_results ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.credentials ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.disputes ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ledger_entries ENABLE ROW LEVEL SECURITY;

-- POLICIES
CREATE POLICY "Users profiles visible to authenticated users" ON public.users FOR SELECT USING (auth.role() = 'authenticated');
CREATE POLICY "Users update own profile" ON public.users FOR UPDATE USING (auth.uid() = id);

CREATE POLICY "Public projects visible to everyone" ON public.projects FOR SELECT USING (true);
CREATE POLICY "Sponsors create projects" ON public.projects FOR INSERT WITH CHECK (auth.uid() = created_by AND EXISTS (SELECT 1 FROM public.users WHERE id = auth.uid() AND role IN ('SPONSOR', 'ADMIN')));
CREATE POLICY "Sponsors update own projects" ON public.projects FOR UPDATE USING (auth.uid() = created_by);

CREATE POLICY "Confidential brief accessible only to authorized members" ON public.project_confidential FOR SELECT USING (
    EXISTS (SELECT 1 FROM public.projects WHERE id = project_confidential.project_id AND created_by = auth.uid()) OR
    EXISTS (SELECT 1 FROM public.users WHERE id = auth.uid() AND role = 'ADMIN') OR
    (
        EXISTS (SELECT 1 FROM public.project_members WHERE project_members.project_id = project_confidential.project_id AND project_members.user_id = auth.uid() AND project_members.status = 'ACTIVE') AND
        EXISTS (SELECT 1 FROM public.charter_acceptances ca JOIN public.charters c ON c.id = ca.charter_id WHERE ca.project_id = project_confidential.project_id AND ca.user_id = auth.uid() AND c.status = 'ACTIVE')
    )
);
CREATE POLICY "Sponsor inserts confidential brief" ON public.project_confidential FOR INSERT WITH CHECK (EXISTS (SELECT 1 FROM public.projects WHERE id = project_id AND created_by = auth.uid()));

CREATE POLICY "View project members" ON public.project_members FOR SELECT USING (EXISTS (SELECT 1 FROM public.project_members WHERE project_id = project_members.project_id AND user_id = auth.uid() AND status = 'ACTIVE') OR EXISTS (SELECT 1 FROM public.projects WHERE id = project_members.project_id AND created_by = auth.uid()) OR EXISTS (SELECT 1 FROM public.users WHERE id = auth.uid() AND role = 'ADMIN'));
CREATE POLICY "Sponsor or self joins project member" ON public.project_members FOR INSERT WITH CHECK (auth.uid() = user_id OR EXISTS (SELECT 1 FROM public.projects WHERE id = project_id AND created_by = auth.uid()));

CREATE POLICY "Public charters viewable" ON public.charters FOR SELECT USING (true);
CREATE POLICY "Sponsor inserts charters" ON public.charters FOR INSERT WITH CHECK (EXISTS (SELECT 1 FROM public.projects WHERE id = project_id AND created_by = auth.uid()));

CREATE POLICY "Users view charter acceptances" ON public.charter_acceptances FOR SELECT USING (auth.uid() = user_id OR EXISTS (SELECT 1 FROM public.projects WHERE id = project_id AND created_by = auth.uid()));
CREATE POLICY "Users sign charter" ON public.charter_acceptances FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "View milestones" ON public.milestones FOR SELECT USING (true);
CREATE POLICY "Sponsor or system inserts milestones" ON public.milestones FOR INSERT WITH CHECK (EXISTS (SELECT 1 FROM public.projects WHERE id = project_id AND created_by = auth.uid()));
CREATE POLICY "Sponsor updates milestones" ON public.milestones FOR UPDATE USING (EXISTS (SELECT 1 FROM public.projects WHERE id = project_id AND created_by = auth.uid()));

CREATE POLICY "View AI actions" ON public.ai_actions FOR SELECT USING (EXISTS (SELECT 1 FROM public.project_members WHERE project_id = ai_actions.project_id AND user_id = auth.uid() AND status = 'ACTIVE'));
CREATE POLICY "Owner inserts AI actions" ON public.ai_actions FOR INSERT WITH CHECK (auth.uid() = human_owner_id);

CREATE POLICY "View contributions" ON public.contributions FOR SELECT USING (EXISTS (SELECT 1 FROM public.project_members WHERE project_id = contributions.project_id AND user_id = auth.uid() AND status = 'ACTIVE') OR EXISTS (SELECT 1 FROM public.projects WHERE id = contributions.project_id AND created_by = auth.uid()));
CREATE POLICY "Active members insert contributions" ON public.contributions FOR INSERT WITH CHECK (auth.uid() = user_id AND EXISTS (SELECT 1 FROM public.project_members WHERE project_id = contributions.project_id AND user_id = auth.uid() AND status = 'ACTIVE'));

CREATE POLICY "View evidence items" ON public.evidence_items FOR SELECT USING (EXISTS (SELECT 1 FROM public.project_members WHERE project_id = evidence_items.project_id AND user_id = auth.uid() AND status = 'ACTIVE'));
CREATE POLICY "Active members insert evidence" ON public.evidence_items FOR INSERT WITH CHECK (auth.uid() = created_by);

CREATE POLICY "View submissions" ON public.submissions FOR SELECT USING (auth.uid() = submitted_by OR EXISTS (SELECT 1 FROM public.projects WHERE id = project_id AND created_by = auth.uid()));
CREATE POLICY "Submitter inserts submission" ON public.submissions FOR INSERT WITH CHECK (auth.uid() = submitted_by);

CREATE POLICY "View reviews" ON public.reviews FOR SELECT USING (true);
CREATE POLICY "Expert inserts review" ON public.reviews FOR INSERT WITH CHECK (auth.uid() = reviewer_id AND EXISTS (SELECT 1 FROM public.users WHERE id = auth.uid() AND role IN ('EXPERT', 'SPONSOR', 'ADMIN')));

CREATE POLICY "View escrow" ON public.escrow_accounts FOR SELECT USING (EXISTS (SELECT 1 FROM public.project_members WHERE project_id = escrow_accounts.project_id AND user_id = auth.uid() AND status = 'ACTIVE') OR EXISTS (SELECT 1 FROM public.projects WHERE id = escrow_accounts.project_id AND created_by = auth.uid()));

CREATE POLICY "View rewards" ON public.reward_allocations FOR SELECT USING (auth.uid() = user_id OR EXISTS (SELECT 1 FROM public.projects WHERE id = project_id AND created_by = auth.uid()));

CREATE POLICY "View candidate profiles" ON public.candidate_profiles FOR SELECT USING (auth.role() = 'authenticated');
CREATE POLICY "View matching results" ON public.matching_results FOR SELECT USING (auth.uid() = candidate_id OR EXISTS (SELECT 1 FROM public.projects WHERE id = project_id AND created_by = auth.uid()));

CREATE POLICY "View credentials" ON public.credentials FOR SELECT USING (true);
CREATE POLICY "View disputes" ON public.disputes FOR SELECT USING (auth.uid() = raised_by OR auth.uid() = against_user OR EXISTS (SELECT 1 FROM public.users WHERE id = auth.uid() AND role = 'ADMIN'));

CREATE POLICY "View ledger entries" ON public.ledger_entries FOR SELECT USING (
    EXISTS (SELECT 1 FROM public.project_members WHERE project_id = ledger_entries.project_id AND user_id = auth.uid() AND status = 'ACTIVE') OR
    EXISTS (SELECT 1 FROM public.projects WHERE id = ledger_entries.project_id AND created_by = auth.uid()) OR
    EXISTS (SELECT 1 FROM public.users WHERE id = auth.uid() AND role = 'ADMIN')
);
