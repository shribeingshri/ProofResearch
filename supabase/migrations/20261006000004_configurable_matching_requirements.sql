-- Supabase Migration: 20261006000004_configurable_matching_requirements.sql
-- ProofResearch Configurable, Versioned, Sponsor + Expert Approved Requirement System

-- 1. MATCHING REQUIREMENT SETS TABLE
CREATE TABLE IF NOT EXISTS public.matching_requirement_sets (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    project_id UUID NOT NULL REFERENCES public.projects(id) ON DELETE CASCADE,
    version VARCHAR(20) NOT NULL DEFAULT 'v1.0',
    status VARCHAR(50) NOT NULL DEFAULT 'DRAFT' CHECK (status IN ('DRAFT', 'AI_PROPOSED', 'PENDING_EXPERT_REVIEW', 'CHANGES_REQUESTED', 'APPROVED', 'SUPERSEDED', 'ARCHIVED')),
    created_by UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    proposed_by UUID REFERENCES public.users(id),
    approved_by UUID REFERENCES public.users(id),
    created_at TIMESTAMPTZ DEFAULT NOW(),
    approved_at TIMESTAMPTZ,
    created_from_ai BOOLEAN DEFAULT FALSE,
    change_reason TEXT DEFAULT '',
    previous_version_id UUID REFERENCES public.matching_requirement_sets(id),
    UNIQUE(project_id, version)
);

-- 2. MATCHING REQUIREMENTS TABLE
CREATE TABLE IF NOT EXISTS public.matching_requirements (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    requirement_set_id UUID NOT NULL REFERENCES public.matching_requirement_sets(id) ON DELETE CASCADE,
    name VARCHAR(255) NOT NULL,
    description TEXT DEFAULT '',
    category VARCHAR(50) NOT NULL CHECK (category IN ('SKILL', 'TECHNOLOGY', 'DOMAIN', 'EXPERIENCE', 'ACHIEVEMENT', 'AVAILABILITY', 'EDUCATION', 'CERTIFICATION', 'RESEARCH_INTEREST', 'CUSTOM')),
    weight NUMERIC(5, 2) NOT NULL CHECK (weight >= 0 AND weight <= 100),
    importance VARCHAR(50) DEFAULT 'REQUIRED' CHECK (importance IN ('REQUIRED', 'PREFERRED', 'OPTIONAL')),
    matching_method VARCHAR(50) DEFAULT 'EXACT' CHECK (matching_method IN ('EXACT', 'SEMANTIC', 'DOMAIN_AFFINITY', 'FRAMEWORK_AFFINITY', 'NUMERIC_THRESHOLD', 'BOOLEAN', 'RANGE', 'CUSTOM')),
    metadata JSONB DEFAULT '{}'::jsonb,
    sort_order INT DEFAULT 0,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- INDEXES
CREATE INDEX IF NOT EXISTS idx_req_sets_project ON public.matching_requirement_sets(project_id, status);
CREATE INDEX IF NOT EXISTS idx_requirements_set ON public.matching_requirements(requirement_set_id);

-- ENABLE RLS
ALTER TABLE public.matching_requirement_sets ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.matching_requirements ENABLE ROW LEVEL SECURITY;

-- POLICIES FOR MATCHING REQUIREMENT SETS
CREATE POLICY "Public/Authenticated view requirement sets" 
ON public.matching_requirement_sets FOR SELECT 
USING (true);

CREATE POLICY "Sponsors or system create requirement sets" 
ON public.matching_requirement_sets FOR INSERT 
WITH CHECK (auth.uid() = created_by OR EXISTS (SELECT 1 FROM public.projects WHERE id = project_id AND created_by = auth.uid()));

CREATE POLICY "Sponsors or experts update requirement sets" 
ON public.matching_requirement_sets FOR UPDATE 
USING (EXISTS (SELECT 1 FROM public.projects WHERE id = project_id AND created_by = auth.uid()) OR EXISTS (SELECT 1 FROM public.users WHERE id = auth.uid() AND role IN ('EXPERT', 'ADMIN')));

-- POLICIES FOR MATCHING REQUIREMENTS
CREATE POLICY "Public/Authenticated view requirements" 
ON public.matching_requirements FOR SELECT 
USING (true);

CREATE POLICY "Sponsor manages requirements for draft set" 
ON public.matching_requirements FOR INSERT 
WITH CHECK (EXISTS (SELECT 1 FROM public.matching_requirement_sets mrs JOIN public.projects p ON p.id = mrs.project_id WHERE mrs.id = requirement_set_id AND (p.created_by = auth.uid() OR mrs.created_by = auth.uid())));

CREATE POLICY "Sponsor updates requirements" 
ON public.matching_requirements FOR UPDATE 
USING (EXISTS (SELECT 1 FROM public.matching_requirement_sets mrs JOIN public.projects p ON p.id = mrs.project_id WHERE mrs.id = requirement_set_id AND (p.created_by = auth.uid() OR mrs.created_by = auth.uid())));

CREATE POLICY "Sponsor deletes requirements" 
ON public.matching_requirements FOR DELETE 
USING (EXISTS (SELECT 1 FROM public.matching_requirement_sets mrs JOIN public.projects p ON p.id = mrs.project_id WHERE mrs.id = requirement_set_id AND (p.created_by = auth.uid() OR mrs.created_by = auth.uid())));
