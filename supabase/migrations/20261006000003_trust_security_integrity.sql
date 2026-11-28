-- Supabase Migration: 20261006000003_trust_security_integrity.sql
-- ProofResearch Section 4: Trust, Security & Integrity Database Schema Enhancements

-- 1. ACCESS LOGS TABLE (Insider Theft Protection & Download Auditing)
CREATE TABLE IF NOT EXISTS public.access_logs (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    project_id UUID NOT NULL REFERENCES public.projects(id) ON DELETE CASCADE,
    artifact_id VARCHAR(255) NOT NULL,
    artifact_type VARCHAR(100) NOT NULL CHECK (artifact_type IN ('CONFIDENTIAL_BRIEF', 'SUBMISSION', 'CONTRIBUTION_EVIDENCE', 'DATASET', 'CODE_ARTIFACT')),
    action VARCHAR(50) NOT NULL CHECK (action IN ('VIEW', 'DOWNLOAD', 'EXPORT')),
    ip_address VARCHAR(45) DEFAULT '127.0.0.1',
    user_agent TEXT DEFAULT 'ProofResearch Secure Client',
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- Index for fast access history lookup per project/user
CREATE INDEX IF NOT EXISTS idx_access_logs_project_user ON public.access_logs(project_id, user_id);

-- 2. CONFLICT OF INTEREST (COI) DECLARATIONS TABLE
CREATE TABLE IF NOT EXISTS public.coi_declarations (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    project_id UUID NOT NULL REFERENCES public.projects(id) ON DELETE CASCADE,
    has_conflict BOOLEAN NOT NULL DEFAULT FALSE,
    conflict_details TEXT DEFAULT '',
    status VARCHAR(50) DEFAULT 'DECLARED' CHECK (status IN ('DECLARED', 'REVIEWED', 'CLEARED')),
    declared_at TIMESTAMPTZ DEFAULT NOW(),
    UNIQUE(user_id, project_id)
);

-- 3. EXTEND CONTRIBUTIONS TABLE WITH MANDATORY AI-USE DECLARATION FIELDS
ALTER TABLE public.contributions 
ADD COLUMN IF NOT EXISTS ai_tool VARCHAR(100) DEFAULT '',
ADD COLUMN IF NOT EXISTS ai_purpose TEXT DEFAULT '',
ADD COLUMN IF NOT EXISTS ai_description TEXT DEFAULT '',
ADD COLUMN IF NOT EXISTS ai_declared_at TIMESTAMPTZ;

-- 4. EXTEND CANDIDATE PROFILES WITH IDENTITY HASH FOR DUPLICATE VERIFICATION PROTECTION
ALTER TABLE public.candidate_profiles
ADD COLUMN IF NOT EXISTS identity_hash VARCHAR(64) UNIQUE;

-- ENABLE RLS ON NEW TABLES
ALTER TABLE public.access_logs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.coi_declarations ENABLE ROW LEVEL SECURITY;

-- POLICIES FOR ACCESS LOGS
CREATE POLICY "Users view own access logs or project sponsors view project access logs" 
ON public.access_logs FOR SELECT 
USING (
    auth.uid() = user_id OR 
    EXISTS (SELECT 1 FROM public.projects WHERE id = project_id AND created_by = auth.uid()) OR
    EXISTS (SELECT 1 FROM public.users WHERE id = auth.uid() AND role = 'ADMIN')
);

CREATE POLICY "Authenticated users log artifact access" 
ON public.access_logs FOR INSERT 
WITH CHECK (auth.uid() = user_id);

-- POLICIES FOR COI DECLARATIONS
CREATE POLICY "View COI declarations" 
ON public.coi_declarations FOR SELECT 
USING (
    auth.uid() = user_id OR 
    EXISTS (SELECT 1 FROM public.projects WHERE id = project_id AND created_by = auth.uid()) OR
    EXISTS (SELECT 1 FROM public.users WHERE id = auth.uid() AND role = 'ADMIN')
);

CREATE POLICY "Users submit COI declaration" 
ON public.coi_declarations FOR INSERT 
WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users update own COI declaration" 
ON public.coi_declarations FOR UPDATE 
USING (auth.uid() = user_id);
