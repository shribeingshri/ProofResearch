-- Supabase Migration: 20261006000011_project_similarity_analyses.sql
-- ProofResearch ML Semantic Similarity Analyses & Persistence Table

CREATE TABLE IF NOT EXISTS public.project_similarity_analyses (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    project_id UUID REFERENCES public.projects(id) ON DELETE SET NULL,
    submission_id UUID REFERENCES public.submissions(id) ON DELETE SET NULL,
    reference_text_hash VARCHAR(64) NOT NULL,
    submission_text_hash VARCHAR(64) NOT NULL,
    reference_embedding_hash VARCHAR(64) NOT NULL,
    submission_embedding_hash VARCHAR(64) NOT NULL,
    model_name VARCHAR(100) NOT NULL DEFAULT 'sentence-transformers/all-MiniLM-L6-v2',
    model_version VARCHAR(50) NOT NULL DEFAULT 'proofresearch-semantic-v1',
    embedding_dimension INTEGER NOT NULL DEFAULT 384,
    cosine_similarity NUMERIC(5, 4) NOT NULL,
    cosine_percentage NUMERIC(5, 2) NOT NULL,
    ml_probability NUMERIC(5, 4),
    classification VARCHAR(20) NOT NULL CHECK (classification IN ('LOW', 'MODERATE', 'HIGH', 'VERY_HIGH')),
    requires_human_review BOOLEAN NOT NULL DEFAULT TRUE,
    review_status VARCHAR(50) NOT NULL DEFAULT 'PENDING' CHECK (review_status IN ('PENDING', 'APPROVED', 'REJECTED', 'REVISION_REQUIRED')),
    reviewer_id UUID REFERENCES public.users(id),
    reviewed_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- INDEXES
CREATE INDEX IF NOT EXISTS idx_similarity_project ON public.project_similarity_analyses(project_id);
CREATE INDEX IF NOT EXISTS idx_similarity_ref_hash ON public.project_similarity_analyses(reference_text_hash);
CREATE INDEX IF NOT EXISTS idx_similarity_sub_hash ON public.project_similarity_analyses(submission_text_hash);

-- ENABLE ROW LEVEL SECURITY
ALTER TABLE public.project_similarity_analyses ENABLE ROW LEVEL SECURITY;

-- RLS POLICIES
CREATE POLICY "View similarity analyses" ON public.project_similarity_analyses
    FOR SELECT USING (auth.role() = 'authenticated');

CREATE POLICY "Insert similarity analyses" ON public.project_similarity_analyses
    FOR INSERT WITH CHECK (auth.role() = 'authenticated');

CREATE POLICY "Update similarity analyses" ON public.project_similarity_analyses
    FOR UPDATE USING (auth.role() = 'authenticated');
