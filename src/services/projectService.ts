import { supabase, isSupabaseConfigured } from '../lib/supabase';
import { Project, ProjectConfidential, Milestone } from '../types';
import { MOCK_PROJECTS, MOCK_PROJECT_CONFIDENTIAL, MOCK_MILESTONES, MOCK_USERS } from '../data/mockData';
import { ledgerService } from './ledgerService';

import { projectExitService } from './projectExitService';
import { charterService } from './charterService';

export const projectService = {
  /**
   * Fetch public summary list for all projects.
   */
  async getProjects(): Promise<Project[]> {
    if (isSupabaseConfigured) {
      try {
        const { data, error } = await supabase
          .from('projects')
          .select('*, sponsor_profile:created_by(*)')
          .neq('status', 'DRAFT');
        if (data && !error) {
          return data as Project[];
        }
      } catch (err) {
        console.warn('Projects fetch error', err);
      }
    }
    const isTest = import.meta.env.MODE === 'test';
    return (isTest || import.meta.env.VITE_USE_MOCK_DATA === 'true') ? MOCK_PROJECTS : [];
  },

  /**
   * Fetch single project by ID with creator profile.
   */
  async getProjectById(id: string): Promise<Project | null> {
    if (isSupabaseConfigured) {
      try {
        const { data, error } = await supabase
          .from('projects')
          .select('*, sponsor_profile:created_by(*)')
          .eq('id', id)
          .single();
        if (data && !error) {
          return data as Project;
        }
      } catch (err) {
        console.warn('Project fetch error', err);
      }
    }
    const isTest = import.meta.env.MODE === 'test';
    return (isTest || import.meta.env.VITE_USE_MOCK_DATA === 'true') ? (MOCK_PROJECTS.find(p => p.id === id) || null) : null;
  },

  /**
   * Fetch confidential brief for a project.
   * Enforces RLS and membership gates (blocks unaccepted or LEFT members).
   */
  async getConfidentialBrief(projectId: string, userId: string): Promise<ProjectConfidential | null> {
    // Check if user has exited
    const hasExited = await projectExitService.isMemberExited(projectId, userId);
    if (hasExited) {
      console.warn(`Confidential brief access DENIED for exited user ${userId} on project ${projectId}`);
      return null;
    }

    // Check if user has accepted charter or is sponsor
    const project = await this.getProjectById(projectId);
    const isSponsor = project?.created_by === userId;
    const hasAccepted = await charterService.hasAcceptedCharter(projectId, userId);

    if (!isSponsor && !hasAccepted) {
      return null;
    }

    if (isSupabaseConfigured) {
      try {
        const { data, error } = await supabase
          .from('project_confidential')
          .select('*')
          .eq('project_id', projectId)
          .single();
        if (data && !error) {
          return data as ProjectConfidential;
        }
      } catch (err) {
        console.warn('Confidential brief access restricted or failed', err);
      }
    }
    const isTest = import.meta.env.MODE === 'test';
    return (isTest || import.meta.env.VITE_USE_MOCK_DATA === 'true') ? (MOCK_PROJECT_CONFIDENTIAL.find(b => b.project_id === projectId) || null) : null;
  },

  /**
   * Create a new research project (Sponsor role).
   * Stores public metadata in `projects` and brief in `project_confidential`.
   */
  async createProject(
    payload: {
      title: string;
      public_summary: string;
      confidential_brief: string;
      engagement_model: 'FUNDED' | 'KNOWLEDGE_SHARING';
      budget: number;
      confidentiality_level: 'PUBLIC' | 'MEDIUM' | 'HIGH';
      novelty_assessment_id?: string;
    },
    creatorId: string
  ): Promise<Project> {
    const newProjectId = `p-${Date.now()}`;
    const newProject: Project = {
      id: newProjectId,
      title: payload.title,
      public_summary: payload.public_summary,
      engagement_model: payload.engagement_model,
      budget: payload.budget,
      currency: 'INR',
      status: 'OPEN',
      created_by: creatorId,
      confidentiality_level: payload.confidentiality_level,
      created_at: new Date().toISOString(),
      sponsor_profile: MOCK_USERS.find(u => u.id === creatorId) || MOCK_USERS[0]
    };

    const newConfidential: ProjectConfidential = {
      id: `b-${Date.now()}`,
      project_id: newProjectId,
      confidential_brief: payload.confidential_brief,
      created_at: new Date().toISOString()
    };

    if (isSupabaseConfigured) {
      try {
        const { data: projData, error: projErr } = await supabase
          .from('projects')
          .insert(newProject)
          .select()
          .single();

        if (projData && !projErr) {
          await supabase
            .from('project_confidential')
            .insert(newConfidential);
        }
      } catch (err) {
        console.warn('Supabase project creation fallback to memory', err);
      }
    }

    MOCK_PROJECTS.unshift(newProject);
    MOCK_PROJECT_CONFIDENTIAL.unshift(newConfidential);

    // Record creation event in hash ledger
    await ledgerService.appendEntry({
      projectId: newProjectId,
      actorId: creatorId,
      action: 'CREATE_PROJECT',
      entityType: 'PROJECT',
      entityId: newProjectId,
      payload: {
        title: payload.title,
        budget: payload.budget,
        model: payload.engagement_model,
        novelty_assessment_id: payload.novelty_assessment_id || null
      }
    });

    // Record publication lifecycle event in hash ledger
    await ledgerService.appendEntry({
      projectId: newProjectId,
      actorId: creatorId,
      action: 'PROJECT_PUBLISHED',
      entityType: 'PROJECT',
      entityId: newProjectId,
      payload: {
        title: payload.title,
        status: 'PUBLISHED',
        charterVersion: 'v1.0',
        novelty_assessment_id: payload.novelty_assessment_id || null,
        timestamp: new Date().toISOString()
      }
    });

    return newProject;
  },

  /**
   * Fetch milestones for a project.
   */
  async getMilestones(projectId: string): Promise<Milestone[]> {
    if (isSupabaseConfigured) {
      try {
        const { data, error } = await supabase
          .from('milestones')
          .select('*')
          .eq('project_id', projectId)
          .order('created_at', { ascending: true });
        if (data && !error) {
          return data as Milestone[];
        }
      } catch (err) {
        console.warn('Milestones fetch error', err);
      }
    }
    const isTest = import.meta.env.MODE === 'test';
    return (isTest || import.meta.env.VITE_USE_MOCK_DATA === 'true') ? MOCK_MILESTONES.filter(m => m.project_id === projectId) : [];
  },

  /**
   * Human approval gate for AI-proposed milestone.
   */
  async approveMilestone(milestoneId: string, sponsorId: string): Promise<Milestone> {
    const milestone = MOCK_MILESTONES.find(m => m.id === milestoneId);
    if (!milestone) throw new Error('Milestone not found');

    milestone.status = 'ACTIVE';
    milestone.human_approved = true;

    if (isSupabaseConfigured) {
      try {
        await supabase
          .from('milestones')
          .update({ status: 'ACTIVE', human_approved: true })
          .eq('id', milestoneId);
      } catch (err) {
        console.warn('Supabase milestone update error', err);
      }
    }

    // Record approval in ledger
    await ledgerService.appendEntry({
      projectId: milestone.project_id,
      actorId: sponsorId,
      action: 'APPROVE_MILESTONE',
      entityType: 'MILESTONE',
      entityId: milestoneId,
      payload: { title: milestone.title, status: 'ACTIVE' }
    });

    return milestone;
  }
};
