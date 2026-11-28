-- Migration: Configurable Reward Engine
-- Description: Enables configurable per-charter reward splits and enforces database validation constraints

-- Add check constraint for valid percentage sum (100%) if percentages are provided in reward_terms
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint WHERE conname = 'check_charter_reward_terms_valid'
  ) THEN
    ALTER TABLE public.charters
    ADD CONSTRAINT check_charter_reward_terms_valid
    CHECK (
      reward_terms IS NULL OR reward_terms = '{}'::jsonb OR (
        -- Standard decimal format compatibility
        (reward_terms->>'expert_share')::numeric IS NOT NULL
      ) OR (
        -- Configurable integer percentage format
        (reward_terms->>'platformFeePercent')::numeric >= 0 AND
        (reward_terms->>'aiComputeReservePercent')::numeric >= 0 AND
        (reward_terms->>'expertSharePercent')::numeric >= 0 AND
        (reward_terms->>'studentPoolPercent')::numeric >= 0 AND
        (reward_terms->>'reservePercent')::numeric >= 0 AND
        (
          (reward_terms->>'platformFeePercent')::numeric +
          (reward_terms->>'aiComputeReservePercent')::numeric +
          (reward_terms->>'expertSharePercent')::numeric +
          (reward_terms->>'studentPoolPercent')::numeric +
          (reward_terms->>'reservePercent')::numeric
        ) = 100
      )
    );
  END IF;
END $$;

-- Policy to allow sponsors to publish new charter versions
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies WHERE policyname = 'Sponsors publish charter versions' AND tablename = 'charters'
  ) THEN
    CREATE POLICY "Sponsors publish charter versions" ON public.charters
    FOR INSERT WITH CHECK (
      EXISTS (
        SELECT 1 FROM public.projects
        WHERE id = project_id AND created_by = auth.uid()
      )
    );
  END IF;
END $$;
