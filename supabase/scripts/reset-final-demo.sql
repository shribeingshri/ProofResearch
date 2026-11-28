-- Supabase Final Demo Database Reset Script
-- Location: supabase/scripts/reset-final-demo.sql
-- Goal: Safely erase all test/seed project application data while preserving protected users & schema infrastructure.

BEGIN;

-- 1. PRE-CLEANUP VERIFICATION: Verify protected users exist before doing anything
DO $$
DECLARE
    user_count INTEGER;
BEGIN
    SELECT COUNT(*) INTO user_count FROM public.users;
    IF user_count < 4 THEN
        RAISE EXCEPTION 'ABORTING RESET: Expected at least 4 protected user profiles, found %', user_count;
    END IF;
END $$;

-- 2. DELETE APPLICATION DATA IN STRICT FOREIGN KEY DEPENDENCY ORDER

-- Level 1: Child tables dependent on milestones, contributions, disputes, or rewards
DELETE FROM public.reward_allocations;
DELETE FROM public.credentials;
DELETE FROM public.commercialisation_events;
DELETE FROM public.guardian_consents;
DELETE FROM public.milestone_disputes;
DELETE FROM public.disputes;
DELETE FROM public.mediation_cases;
DELETE FROM public.project_member_exits;
DELETE FROM public.exploration_submissions;
DELETE FROM public.reviews;
DELETE FROM public.submissions;
DELETE FROM public.evidence_items;

-- Level 2: Contributions & AI Actions
DELETE FROM public.contributions;
DELETE FROM public.ai_actions;

-- Level 3: Milestones & Charter Acceptances
DELETE FROM public.milestones;
DELETE FROM public.charter_acceptances;

-- Level 4: Charters, Members, Matches, Requirements & Novelty Results
DELETE FROM public.charters;
DELETE FROM public.project_members;
DELETE FROM public.matching_results;
DELETE FROM public.matching_requirements;
DELETE FROM public.matching_requirement_sets;
DELETE FROM public.research_novelty_results;
DELETE FROM public.research_novelty_assessments;
DELETE FROM public.coi_declarations;
DELETE FROM public.access_logs;
DELETE FROM public.escrow_accounts;
DELETE FROM public.project_confidential;

-- Level 5: Project Ledger & Main Projects Table
DELETE FROM public.project_ledger;
DELETE FROM public.projects;

-- 3. POST-CLEANUP VERIFICATION: Ensure protected users and candidate profiles remain intact
DO $$
DECLARE
    final_user_count INTEGER;
    project_count INTEGER;
BEGIN
    SELECT COUNT(*) INTO final_user_count FROM public.users;
    SELECT COUNT(*) INTO project_count FROM public.projects;

    IF final_user_count < 4 THEN
        RAISE EXCEPTION 'ROLLBACK TRIGGERED: User count dropped below 4! (Current: %)', final_user_count;
    END IF;

    IF project_count > 0 THEN
        RAISE EXCEPTION 'ROLLBACK TRIGGERED: Project count is not 0! (Current: %)', project_count;
    END IF;

    RAISE NOTICE 'SUCCESS: Database reset verified cleanly. Protected users intact (%), Projects: %', final_user_count, project_count;
END $$;

COMMIT;
