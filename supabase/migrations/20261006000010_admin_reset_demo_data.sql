-- Supabase Migration: 20261006000010_admin_reset_demo_data.sql
-- Administrative Security Definer Function for Safe Final Demo Database Cleanup

CREATE OR REPLACE FUNCTION public.admin_reset_demo_data()
RETURNS JSONB AS $$
DECLARE
    v_users_count INT;
    v_projects_deleted INT;
    v_result JSONB;
BEGIN
    -- 1. Check protected user count before reset
    SELECT COUNT(*) INTO v_users_count FROM public.users;
    IF v_users_count < 4 THEN
        RAISE EXCEPTION 'ABORTING RESET: Protected user profiles count (%) is below threshold (4)', v_users_count;
    END IF;

    -- 2. Clear all application / project tables in strict foreign key dependency order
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
    DELETE FROM public.contributions;
    DELETE FROM public.ai_actions;
    DELETE FROM public.milestones;
    DELETE FROM public.charter_acceptances;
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
    
    IF EXISTS (SELECT FROM pg_tables WHERE schemaname = 'public' AND tablename = 'project_ledger') THEN
        DELETE FROM public.project_ledger;
    END IF;

    IF EXISTS (SELECT FROM pg_tables WHERE schemaname = 'public' AND tablename = 'ledger_entries') THEN
        DELETE FROM public.ledger_entries;
    END IF;

    -- Clear main projects table
    WITH deleted_projects AS (
        DELETE FROM public.projects RETURNING id
    )
    SELECT COUNT(*) INTO v_projects_deleted FROM deleted_projects;

    -- 3. Verify target state post-cleanup
    SELECT COUNT(*) INTO v_users_count FROM public.users;

    v_result := jsonb_build_object(
        'success', true,
        'protected_users_count', v_users_count,
        'projects_deleted', v_projects_deleted,
        'message', 'All application/project data erased successfully. Users & schema preserved.'
    );

    RETURN v_result;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;
