-- Migration: Four Engagement Models and Comprehensive Project Charter Fields
-- Description: Expands engagement_model check constraint to support FUNDED, STIPEND, KNOWLEDGE_SHARING, INSTITUTIONAL_CREDIT

-- Update check constraint on projects.engagement_model
DO $$
BEGIN
  IF EXISTS (
    SELECT 1 FROM pg_constraint WHERE conname = 'projects_engagement_model_check'
  ) THEN
    ALTER TABLE public.projects DROP CONSTRAINT projects_engagement_model_check;
  END IF;

  ALTER TABLE public.projects
  ADD CONSTRAINT projects_engagement_model_check
  CHECK (engagement_model IN ('FUNDED', 'STIPEND', 'KNOWLEDGE_SHARING', 'INSTITUTIONAL_CREDIT'));
END $$;

-- Update charters table with additional handbook charter section columns
ALTER TABLE public.charters
ADD COLUMN IF NOT EXISTS stipend_amount NUMERIC(12, 2) DEFAULT 0.00,
ADD COLUMN IF NOT EXISTS institutional_credit_terms TEXT DEFAULT '',
ADD COLUMN IF NOT EXISTS institution_name TEXT DEFAULT '',
ADD COLUMN IF NOT EXISTS eligibility_terms TEXT DEFAULT '',
ADD COLUMN IF NOT EXISTS time_commitment_terms TEXT DEFAULT '',
ADD COLUMN IF NOT EXISTS license_terms TEXT DEFAULT '',
ADD COLUMN IF NOT EXISTS embargo_terms TEXT DEFAULT '',
ADD COLUMN IF NOT EXISTS data_sensitivity_terms TEXT DEFAULT '',
ADD COLUMN IF NOT EXISTS permitted_ai_tools TEXT[] DEFAULT '{}',
ADD COLUMN IF NOT EXISTS clawback_terms TEXT DEFAULT '';

-- Update charter_acceptances table to store model acknowledgement
ALTER TABLE public.charter_acceptances
ADD COLUMN IF NOT EXISTS engagement_model VARCHAR(50) DEFAULT 'FUNDED',
ADD COLUMN IF NOT EXISTS model_acknowledged BOOLEAN DEFAULT TRUE;
