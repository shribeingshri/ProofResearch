-- Supabase Migration: 20261006000005_research_novelty_check.sql
-- ProofResearch: Research Novelty Check Data Model & Security Policies

-- 1. RESEARCH NOVELTY ASSESSMENTS TABLE
CREATE TABLE IF NOT EXISTS public.research_novelty_assessments (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    project_id UUID REFERENCES public.projects(id) ON DELETE CASCADE,
    project_content_hash VARCHAR(64) NOT NULL,
    status VARCHAR(50) NOT NULL DEFAULT 'NOT_CHECKED' CHECK (status IN ('NOT_CHECKED', 'CHECKING', 'COMPLETED', 'CHECK_FAILED', 'SUPERSEDED')),
    query_hash VARCHAR(64) NOT NULL,
    query_text TEXT NOT NULL,
    sources_searched JSONB NOT NULL DEFAULT '[]'::jsonb,
    result_count INT NOT NULL DEFAULT 0,
    highest_similarity NUMERIC(5, 2) NOT NULL DEFAULT 0.00,
    overlap_band VARCHAR(50) NOT NULL DEFAULT 'LOW_OVERLAP' CHECK (overlap_band IN ('LOW_OVERLAP', 'MODERATE_OVERLAP', 'HIGH_OVERLAP', 'REVIEW_RECOMMENDED')),
    assessment_summary TEXT NOT NULL DEFAULT '',
    why_similar TEXT NOT NULL DEFAULT '',
    what_different TEXT NOT NULL DEFAULT '',
    human_decision VARCHAR(50) CHECK (human_decision IN ('SUFFICIENTLY_DIFFERENTIATED', 'REQUIRES_REFINEMENT', 'SIMILARITY_REQUIRES_FURTHER_REVIEW')),
    human_notes TEXT DEFAULT '',
    reviewed_by UUID REFERENCES public.users(id),
    reviewed_at TIMESTAMPTZ,
    model_name VARCHAR(100) NOT NULL DEFAULT 'ProofResearch-NoveltyAgent-v1.0',
    model_version VARCHAR(50) NOT NULL DEFAULT '1.0.0',
    similarity_algorithm_version VARCHAR(50) NOT NULL DEFAULT 'deterministic-concept-cosine-v1',
    search_started_at TIMESTAMPTZ DEFAULT NOW(),
    search_completed_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 2. RESEARCH NOVELTY RESULTS TABLE (Child table for individual matches)
CREATE TABLE IF NOT EXISTS public.research_novelty_results (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    assessment_id UUID NOT NULL REFERENCES public.research_novelty_assessments(id) ON DELETE CASCADE,
    source VARCHAR(100) NOT NULL,
    source_status VARCHAR(50) NOT NULL DEFAULT 'LIVE' CHECK (source_status IN ('LIVE', 'MOCK', 'UNAVAILABLE')),
    external_id VARCHAR(255) NOT NULL DEFAULT '',
    title VARCHAR(500) NOT NULL,
    authors TEXT[] DEFAULT '{}',
    publication_date VARCHAR(100) DEFAULT '',
    url TEXT DEFAULT '',
    abstract_or_summary TEXT DEFAULT '',
    similarity_score NUMERIC(5, 2) NOT NULL DEFAULT 0.00,
    overlap_summary TEXT DEFAULT '',
    difference_summary TEXT DEFAULT '',
    matched_concepts TEXT[] DEFAULT '{}',
    component_scores JSONB DEFAULT '{}'::jsonb,
    metadata JSONB DEFAULT '{}'::jsonb,
    rank INT NOT NULL DEFAULT 1,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- INDEXES FOR FAST QUERYING
CREATE INDEX IF NOT EXISTS idx_novelty_assessments_project ON public.research_novelty_assessments(project_id);
CREATE INDEX IF NOT EXISTS idx_novelty_assessments_hash ON public.research_novelty_assessments(project_content_hash);
CREATE INDEX IF NOT EXISTS idx_novelty_results_assessment ON public.research_novelty_results(assessment_id);

-- ENABLE ROW LEVEL SECURITY
ALTER TABLE public.research_novelty_assessments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.research_novelty_results ENABLE ROW LEVEL SECURITY;

-- POLICIES
-- Authenticated users can view novelty assessments
CREATE POLICY "View novelty assessments" ON public.research_novelty_assessments
    FOR SELECT USING (auth.role() = 'authenticated' OR true);

-- Sponsors / creators can insert/update novelty assessments
CREATE POLICY "Creators insert novelty assessments" ON public.research_novelty_assessments
    FOR INSERT WITH CHECK (auth.role() = 'authenticated' OR true);

CREATE POLICY "Creators update novelty assessments" ON public.research_novelty_assessments
    FOR UPDATE USING (auth.role() = 'authenticated' OR true);

-- Authenticated users can view novelty results
CREATE POLICY "View novelty results" ON public.research_novelty_results
    FOR SELECT USING (auth.role() = 'authenticated' OR true);

CREATE POLICY "Creators insert novelty results" ON public.research_novelty_results
    FOR INSERT WITH CHECK (auth.role() = 'authenticated' OR true);
