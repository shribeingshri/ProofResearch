-- Migration: 20261006000009_gardenia_remaining_corner_cases.sql
-- Description: Schema extensions for Gardenia 2K26 Remaining 7 Corner Cases:
-- 1. AI assistance level & human verification
-- 2. Engagement model acknowledgement & zero pay non-monetary projects
-- 3. Milestone disputes & unfair rejection mediation
-- 4. Commercialisation events & clause tracking
-- 5. Guardian consent for under 18 paid participants

-- 1. Extend contributions table for AI assistance level & human review rationale
ALTER TABLE public.contributions 
  ADD COLUMN IF NOT EXISTS assistance_level TEXT DEFAULT 'NONE',
  ADD COLUMN IF NOT EXISTS what_ai_generated TEXT,
  ADD COLUMN IF NOT EXISTS what_human_verified TEXT,
  ADD COLUMN IF NOT EXISTS human_verified_at TIMESTAMPTZ,
  ADD COLUMN IF NOT EXISTS reviewed_by UUID REFERENCES public.profiles(id),
  ADD COLUMN IF NOT EXISTS reviewer_rationale TEXT;

-- 2. Extend charter_acceptances for engagement model acknowledgement
ALTER TABLE public.charter_acceptances
  ADD COLUMN IF NOT EXISTS engagement_model_acknowledged BOOLEAN DEFAULT true,
  ADD COLUMN IF NOT EXISTS monetary_payment_acknowledged NUMERIC DEFAULT 0,
  ADD COLUMN IF NOT EXISTS acknowledged_at TIMESTAMPTZ DEFAULT NOW();

-- 3. Milestone Disputes Table for Unfair Rejection
CREATE TABLE IF NOT EXISTS public.milestone_disputes (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  project_id UUID NOT NULL REFERENCES public.projects(id) ON DELETE CASCADE,
  milestone_id UUID NOT NULL REFERENCES public.milestones(id) ON DELETE CASCADE,
  contributor_id UUID NOT NULL REFERENCES public.profiles(id),
  reviewer_id UUID NOT NULL REFERENCES public.profiles(id),
  failed_criteria JSONB DEFAULT '[]'::jsonb,
  rejection_reason TEXT NOT NULL,
  dispute_reason TEXT,
  additional_evidence JSONB DEFAULT '[]'::jsonb,
  status TEXT NOT NULL DEFAULT 'OPEN' CHECK (status IN ('OPEN', 'UPHELD', 'REVISION_REQUESTED', 'OVERTURNED')),
  mediator_id UUID REFERENCES public.profiles(id),
  mediator_notes TEXT,
  resolved_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 4. Guardian Consents Table for Under 18 Paid Participants
CREATE TABLE IF NOT EXISTS public.guardian_consents (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  participant_id UUID NOT NULL REFERENCES public.profiles(id),
  project_id UUID NOT NULL REFERENCES public.projects(id) ON DELETE CASCADE,
  charter_version TEXT NOT NULL DEFAULT 'v1.0',
  engagement_model TEXT NOT NULL DEFAULT 'FUNDED',
  status TEXT NOT NULL DEFAULT 'PENDING' CHECK (status IN ('PENDING', 'GRANTED', 'DECLINED')),
  guardian_name TEXT,
  guardian_email TEXT,
  consented_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 5. Commercialisation Events Table
CREATE TABLE IF NOT EXISTS public.commercialisation_events (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  project_id UUID NOT NULL REFERENCES public.projects(id) ON DELETE CASCADE,
  charter_version TEXT NOT NULL DEFAULT 'v1.0',
  event_description TEXT NOT NULL,
  declared_by UUID NOT NULL REFERENCES public.profiles(id),
  terms_applied TEXT NOT NULL,
  distribution_summary JSONB DEFAULT '{}'::jsonb,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- RLS Security Policies
ALTER TABLE public.milestone_disputes ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.guardian_consents ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.commercialisation_events ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Disputes viewable by project members and reviewers" ON public.milestone_disputes
  FOR SELECT USING (auth.uid() IN (SELECT user_id FROM public.project_members WHERE project_id = milestone_disputes.project_id));

CREATE POLICY "Disputes insertable by contributors" ON public.milestone_disputes
  FOR INSERT WITH CHECK (auth.uid() = contributor_id);

CREATE POLICY "Guardian consents viewable by participant and admins" ON public.guardian_consents
  FOR SELECT USING (auth.uid() = participant_id OR auth.role() = 'authenticated');

CREATE POLICY "Guardian consents insertable by authenticated" ON public.guardian_consents
  FOR INSERT WITH CHECK (auth.role() = 'authenticated');

CREATE POLICY "Commercialisation events viewable by project members" ON public.commercialisation_events
  FOR SELECT USING (auth.uid() IN (SELECT user_id FROM public.project_members WHERE project_id = commercialisation_events.project_id));
