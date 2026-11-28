import React, { useState, useEffect } from 'react';
import { UserProfile, Project, MatchingResult, LedgerEntry } from '../types';
import { authService } from '../services/authService';
import { projectService } from '../services/projectService';
import { matchingService } from '../services/matchingService';
import { ledgerService } from '../services/ledgerService';
import { rewardService } from '../services/rewardService';
import { supabase, isSupabaseConfigured } from '../lib/supabase';
import { Link } from 'react-router-dom';

const SponsorDashboardView: React.FC<{ user: UserProfile, projects: Project[] }> = ({ user, projects }) => {
  const [matches, setMatches] = useState<{ match: MatchingResult, projectTitle: string }[]>([]);
  const [activities, setActivities] = useState<LedgerEntry[]>([]);
  const [escrowLocked, setEscrowLocked] = useState<number>(0);
  const [activeContributors, setActiveContributors] = useState<number>(0);
  const [loading, setLoading] = useState(true);

  const sponsorProjects = projects.filter(p => p.created_by === user.id);

  useEffect(() => {
    let isMounted = true;
    const fetchSponsorData = async () => {
      let totalEscrow = 0;
      let allMatches: { match: MatchingResult, projectTitle: string }[] = [];
      let allActivities: LedgerEntry[] = [];
      let contributors = new Set<string>();

      for (const project of sponsorProjects) {
        try {
          const projectMatches = await matchingService.getMatchingResults(project.id);
          allMatches.push(...projectMatches.map(m => ({ match: m, projectTitle: project.title })));
        } catch (e) {}

        try {
          const projectActivities = await ledgerService.getLedgerEntries(project.id);
          allActivities.push(...projectActivities);
        } catch (e) {}

        try {
          const milestones = await projectService.getMilestones(project.id);
          for (const m of milestones) {
            const escrow = await rewardService.getEscrowAccount(project.id, m.id);
            if (escrow && escrow.amount) {
              totalEscrow += escrow.amount;
            }
          }
        } catch(e) {}
        
        try {
          if (isSupabaseConfigured) {
            const { data } = await supabase.from('project_members').select('*').eq('project_id', project.id).eq('status', 'ACCEPTED').neq('role', 'SPONSOR');
            if (data) {
              data.forEach(member => contributors.add(member.user_id));
            }
          }
        } catch (e) {}
      }

      if (isMounted) {
        setMatches(allMatches.sort((a, b) => b.match.match_score - a.match.match_score));
        setActivities(allActivities.sort((a, b) => new Date(b.created_at || 0).getTime() - new Date(a.created_at || 0).getTime()));
        setEscrowLocked(totalEscrow);
        setActiveContributors(contributors.size);
        setLoading(false);
      }
    };

    fetchSponsorData();
    return () => { isMounted = false; };
  }, [sponsorProjects]);

  if (loading) return <div className="text-sm text-[#888888]">Loading sponsor dashboard...</div>;

  return (
    <>
      <div className="grid grid-cols-2 lg:grid-cols-4 gap-3">
        <div className="p-3.5 bg-white border border-neutral-200 rounded-md">
          <div className="text-[11px] font-medium text-neutral-500 uppercase tracking-wider">Active Projects</div>
          <div className="text-2xl font-bold text-neutral-900 mt-1">{sponsorProjects.length}</div>
        </div>
        <div className="p-3.5 bg-white border border-neutral-200 rounded-md">
          <div className="text-[11px] font-medium text-neutral-500 uppercase tracking-wider">Escrow Locked</div>
          <div className="text-2xl font-bold text-neutral-900 mt-1">₹{escrowLocked.toLocaleString()}</div>
        </div>
        <div className="p-3.5 bg-white border border-neutral-200 rounded-md">
          <div className="text-[11px] font-medium text-neutral-500 uppercase tracking-wider">Active Contributors</div>
          <div className="text-2xl font-bold text-neutral-900 mt-1">{activeContributors}</div>
        </div>
        <div className="p-3.5 bg-white border border-neutral-200 rounded-md">
          <div className="text-[11px] font-medium text-neutral-500 uppercase tracking-wider">Candidate Matches</div>
          <div className="text-2xl font-bold text-neutral-900 mt-1">{matches.length}</div>
        </div>
      </div>

      <div className="space-y-4 pt-2">
        <div className="flex items-center justify-between border-b border-[#E5E5E5] pb-3">
          <h2 className="text-base font-semibold text-[#000000] tracking-tight">SPONSORED RESEARCH PROJECTS</h2>
          <span className="text-xs font-mono text-neutral-500">{sponsorProjects.length} Active Project{sponsorProjects.length !== 1 ? 's' : ''}</span>
        </div>
        
        {sponsorProjects.length === 0 ? (
          <div className="text-sm text-[#666666] py-4">
            No active research projects.
            <div className="mt-4">
              <Link to="/sponsor/projects/new" className="px-4 py-2 bg-[#000000] hover:bg-[#1A1A1A] text-[#FFFFFF] text-xs font-medium rounded transition-colors inline-flex items-center justify-center shrink-0">
                + Create Research Project
              </Link>
            </div>
          </div>
        ) : (
          <div className="divide-y divide-[#E5E5E5] border-t border-b border-[#E5E5E5]">
            {sponsorProjects.map(project => (
              <div key={project.id} className="py-5 flex flex-col md:flex-row md:items-center justify-between gap-6 hover:bg-[#F5F5F5] px-2 transition-colors">
                <div className="space-y-1.5 max-w-3xl">
                  <h3 className="text-base font-medium text-[#000000] leading-snug">{project.title}</h3>
                  <p className="text-xs text-[#666666]">{user.institution || 'Sponsor'} · Sponsor Ownership</p>
                  <div className="text-xs text-[#888888] pt-1">
                    {project.status} · Total Budget: ₹{project.budget?.toLocaleString() || 0}
                  </div>
                </div>
                <div className="shrink-0">
                  <Link to={`/projects/${project.id}`} className="text-xs font-medium text-[#000000] hover:underline">Manage Project →</Link>
                </div>
              </div>
            ))}
          </div>
        )}
      </div>

      <div className="space-y-4">
        <div className="flex items-center justify-between border-b border-[#E5E5E5] pb-3">
          <h2 className="text-lg font-medium text-[#000000]">CANDIDATE MATCHES</h2>
        </div>
        
        {matches.length === 0 ? (
          <div className="text-sm text-[#666666] py-4">No candidate matches yet.</div>
        ) : (
          <div className="divide-y divide-[#E5E5E5] border-t border-b border-[#E5E5E5]">
            {matches.slice(0, 5).map(m => (
              <div key={m.match.id} className="py-4 flex flex-col md:flex-row md:items-center justify-between gap-4 hover:bg-[#F5F5F5] px-2 transition-colors">
                <div>
                  <div className="font-semibold text-[#000000] text-sm">{(m.match as any).candidate_profile?.profile?.full_name || 'Candidate'}</div>
                  <div className="text-xs text-[#666666]">{(m.match as any).candidate_profile?.profile?.institution || 'Unknown Institution'}</div>
                  <div className="text-xs text-[#888888] mt-0.5">Match Fit: {m.match.match_score}% · {m.projectTitle}</div>
                </div>
                <Link to={`/projects/${m.match.project_id}/matching`} className="text-xs font-medium text-[#000000] hover:underline">View Candidate Fit →</Link>
              </div>
            ))}
          </div>
        )}
      </div>

      <div className="space-y-4">
        <h2 className="text-lg font-medium text-[#000000] border-b border-[#E5E5E5] pb-3">SPONSOR ACTIVITY FEED</h2>
        
        {activities.length === 0 ? (
          <div className="text-sm text-[#666666] py-4">No recent activity.</div>
        ) : (
          <div className="space-y-3 font-mono text-xs">
            {activities.slice(0, 10).map((activity, i) => {
              const timeString = activity.created_at ? new Date(activity.created_at).toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' }) : '';
              
              let payloadPreview = '';
              try {
                if (typeof activity.payload === 'object' && activity.payload !== null) {
                   const title = (activity.payload as any).title || (activity.payload as any).status || '';
                   payloadPreview = title.substring(0, 50);
                }
              } catch (e) {}

              return (
                <div key={activity.id || i} className="flex items-center gap-6 py-2 border-b border-[#E5E5E5]">
                  <span className="text-[#888888] w-14 shrink-0">{timeString}</span>
                  <span className="font-medium text-[#000000] flex-1">{activity.action}</span>
                  <span className="text-[#666666] hidden sm:inline">{payloadPreview}</span>
                </div>
              );
            })}
          </div>
        )}
      </div>
    </>
  );
};

export const DashboardPage: React.FC = () => {
  const [user, setUser] = useState<UserProfile | null>(null);
  const [projects, setProjects] = useState<Project[]>([]);

  useEffect(() => {
    authService.getCurrentProfile().then(setUser);
    projectService.getProjects().then(setProjects);
  }, []);

  if (!user) return null;

  const roleSubtitles = {
    SPONSOR: `Sponsor Overview · ${user.institution || 'MedVision AI Research Institute'}`,
    EXPERT: `Expert Advisor Overview · ${user.institution || 'IIT Department of Computer Science'}`,
    STUDENT: `Student Contributor Overview · ${user.institution || 'National Institute of Technology'}`,
    ADMIN: `Platform Governance Overview · ${user.institution || 'ProofResearch Governance Board'}`,
  };

  return (
    <div className="space-y-12">
      {/* Header Block */}
      <div className="border-b border-[#E5E5E5] pb-8 flex flex-col md:flex-row md:items-end justify-between gap-4">
        <div className="space-y-1">
          <div className="text-xs font-semibold text-[#888888] uppercase tracking-widest">
            OVERVIEW · {user.role}
          </div>
          <h1 className="text-3xl font-medium text-[#000000] tracking-tight">
            {user.full_name}
          </h1>
          <p className="text-sm text-[#666666]">
            {roleSubtitles[user.role]}
          </p>
        </div>

        {user.role === 'SPONSOR' && (
          <Link
            to="/sponsor/projects/new"
            className="px-4 py-2 bg-[#000000] hover:bg-[#1A1A1A] text-[#FFFFFF] text-xs font-medium rounded transition-colors inline-flex items-center justify-center shrink-0"
          >
            + Create Research Project
          </Link>
        )}

        {user.role === 'STUDENT' && (
          <Link
            to="/projects"
            className="px-4 py-2 bg-[#000000] hover:bg-[#1A1A1A] text-[#FFFFFF] text-xs font-medium rounded transition-colors inline-flex items-center justify-center shrink-0"
          >
            Browse Open Projects →
          </Link>
        )}

        {user.role === 'ADMIN' && (
          <Link
            to="/admin/ledger"
            className="px-4 py-2 bg-[#000000] hover:bg-[#1A1A1A] text-[#FFFFFF] text-xs font-medium rounded transition-colors inline-flex items-center justify-center shrink-0"
          >
            Run System Integrity Test →
          </Link>
        )}
      </div>

      {/* ------------------------------------------------------------- */}
      {/* SPONSOR PERSONA DASHBOARD                                     */}
      {/* ------------------------------------------------------------- */}
      {user.role === 'SPONSOR' && (
        <SponsorDashboardView user={user} projects={projects} />
      )}

      {/* ------------------------------------------------------------- */}
      {/* EXPERT PERSONA DASHBOARD                                      */}
      {/* ------------------------------------------------------------- */}
      {user.role === 'EXPERT' && (
        <>
          {/* Section 1: Pending Expert Reviews */}
          <div className="space-y-4">
            <div className="flex items-center justify-between border-b border-[#E5E5E5] pb-3">
              <h2 className="text-lg font-medium text-[#000000]">PENDING EXPERT REVIEWS</h2>
              <span className="text-xs text-[#888888]">1 Action Required</span>
            </div>

            <div className="divide-y divide-[#E5E5E5] border-t border-b border-[#E5E5E5]">
              <div className="py-5 flex flex-col md:flex-row md:items-center justify-between gap-6 hover:bg-[#F5F5F5] px-2 transition-colors">
                <div className="space-y-1.5 max-w-3xl">
                  <h3 className="text-base font-medium text-[#000000] leading-snug">
                    CLAHE Dataset Preprocessing & Quantized PyTorch Pipeline
                  </h3>
                  <p className="text-xs text-[#666666]">Submitted by Rahul Sharma · Diabetic Retinopathy Project</p>
                  <div className="text-xs text-[#888888] pt-1">
                    Similarity Scanner Flag: 87% Code Overlap · Expert Review & Approval Required
                  </div>
                </div>

                <div className="shrink-0">
                  <Link
                    to="/projects/p1111111-1111-1111-1111-111111111111/contributions"
                    className="px-4 py-2 bg-[#000000] text-[#FFFFFF] text-xs font-medium rounded hover:bg-[#1A1A1A] transition-colors"
                  >
                    Review Deliverable →
                  </Link>
                </div>
              </div>
            </div>
          </div>

          {/* Section 2: Advisory Roles & Credit */}
          <div className="space-y-4">
            <div className="flex items-center justify-between border-b border-[#E5E5E5] pb-3">
              <h2 className="text-lg font-medium text-[#000000]">EXPERT ADVISORY ROLES</h2>
              <span className="text-xs text-[#888888]">2 Projects</span>
            </div>

            <div className="divide-y divide-[#E5E5E5] border-t border-b border-[#E5E5E5]">
              <div className="py-4 flex flex-col md:flex-row md:items-center justify-between gap-4 hover:bg-[#F5F5F5] px-2 transition-colors">
                <div>
                  <div className="font-semibold text-[#000000] text-sm">Low-cost detection of diabetic retinopathy</div>
                  <div className="text-xs text-[#666666]">Sponsor: MedVision Labs · Role: Expert Advisor (30% Charter Share)</div>
                  <div className="text-xs text-[#888888] mt-0.5">Calculated Advisor Fee: ₹7,500.00 upon milestone approval</div>
                </div>
                <Link to="/projects/p1111111-1111-1111-1111-111111111111/rewards" className="text-xs font-medium text-[#000000] hover:underline">
                  View Reward Share →
                </Link>
              </div>

              <div className="py-4 flex flex-col md:flex-row md:items-center justify-between gap-4 hover:bg-[#F5F5F5] px-2 transition-colors">
                <div>
                  <div className="font-semibold text-[#000000] text-sm">Image Accessibility & Alt-Text Benchmark</div>
                  <div className="text-xs text-[#666666]">Role: Lead Academic Co-Author & Project Sponsor</div>
                  <div className="text-xs text-[#888888] mt-0.5">Knowledge Sharing · Academic Co-authorship & Credentials</div>
                </div>
                <Link to="/projects/p2222222-2222-2222-2222-222222222222" className="text-xs font-medium text-[#000000] hover:underline">
                  View Initiative →
                </Link>
              </div>
            </div>
          </div>

          {/* Section 3: Expert Activity */}
          <div className="space-y-4">
            <h2 className="text-lg font-medium text-[#000000] border-b border-[#E5E5E5] pb-3">
              EXPERT REVIEWS & VERIFICATIONS
            </h2>

            <div className="space-y-3 font-mono text-xs">
              <div className="flex items-center gap-6 py-2 border-b border-[#E5E5E5]">
                <span className="text-[#888888] w-14 shrink-0">09:18</span>
                <span className="font-medium text-[#000000] flex-1">Similarity Review Completed</span>
                <span className="text-[#666666] hidden sm:inline">Approved CLAHE preprocessing script submission</span>
              </div>
              <div className="flex items-center gap-6 py-2 border-b border-[#E5E5E5]">
                <span className="text-[#888888] w-14 shrink-0">08:30</span>
                <span className="font-medium text-[#000000] flex-1">Charter Verification Signed</span>
                <span className="text-[#666666] hidden sm:inline">Verified Research Charter v1.0 governance rules</span>
              </div>
            </div>
          </div>
        </>
      )}

      {/* ------------------------------------------------------------- */}
      {/* STUDENT PERSONA DASHBOARD                                     */}
      {/* ------------------------------------------------------------- */}
      {user.role === 'STUDENT' && (
        <>
          {/* Section 1: My Research & Signed Charters */}
          <div className="space-y-4">
            <div className="flex items-center justify-between border-b border-[#E5E5E5] pb-3">
              <h2 className="text-lg font-medium text-[#000000]">MY ACTIVE RESEARCH & CHARTERS</h2>
              <span className="text-xs text-[#888888]">1 Active Project</span>
            </div>

            <div className="divide-y divide-[#E5E5E5] border-t border-b border-[#E5E5E5]">
              <div className="py-5 flex flex-col md:flex-row md:items-center justify-between gap-6 hover:bg-[#F5F5F5] px-2 transition-colors">
                <div className="space-y-1.5 max-w-3xl">
                  <h3 className="text-base font-medium text-[#000000] leading-snug">
                    Low-cost detection of diabetic retinopathy from fundus images on edge devices
                  </h3>
                  <p className="text-xs text-[#666666]">Sponsor: MedVision Labs · Contributor Role</p>
                  <div className="text-xs text-[#888888] pt-1">
                    Charter v1.0 Signed ✓ · Confidential Brief Unlocked · Milestone 1 Active
                  </div>
                </div>

                <div className="shrink-0 flex items-center gap-3">
                  <Link
                    to="/projects/p1111111-1111-1111-1111-111111111111/workspace"
                    className="px-4 py-2 bg-[#000000] text-[#FFFFFF] text-xs font-medium rounded hover:bg-[#1A1A1A] transition-colors"
                  >
                    Open Workspace →
                  </Link>
                </div>
              </div>
            </div>
          </div>

          {/* Section 2: Submitted Deliverables & Provenance */}
          <div className="space-y-4">
            <div className="flex items-center justify-between border-b border-[#E5E5E5] pb-3">
              <h2 className="text-lg font-medium text-[#000000]">SUBMITTED EVIDENCE & DELIVERABLES</h2>
              <Link to="/projects/p1111111-1111-1111-1111-111111111111/contributions" className="text-xs text-[#000000] hover:underline">
                View Submissions →
              </Link>
            </div>

            <div className="divide-y divide-[#E5E5E5] border-t border-b border-[#E5E5E5]">
              <div className="py-4 flex flex-col md:flex-row md:items-center justify-between gap-4 hover:bg-[#F5F5F5] px-2 transition-colors">
                <div>
                  <div className="font-semibold text-[#000000] text-sm">CLAHE Preprocessing & Quantized MobileNetV3 Pipeline</div>
                  <div className="text-xs text-[#666666]">Submitted Oct 5, 2026 · Type: CODE · Status: Approved</div>
                  <div className="text-xs font-mono text-[#888888] mt-0.5">SHA-256: 8f21a91c7e...42b0</div>
                </div>
                <div className="text-right">
                  <span className="font-semibold text-[#000000] text-xs block">Impact: 9.2 / 10</span>
                  <span className="text-[11px] text-[#888888]">Weight: 60.714%</span>
                </div>
              </div>
            </div>
          </div>

          {/* Section 3: Earnings & Credentials */}
          <div className="space-y-4">
            <div className="flex items-center justify-between border-b border-[#E5E5E5] pb-3">
              <h2 className="text-lg font-medium text-[#000000]">EARNINGS & VERIFIABLE CREDENTIALS</h2>
              <Link to="/projects/p1111111-1111-1111-1111-111111111111/rewards" className="text-xs text-[#000000] hover:underline">
                View Reward Engine →
              </Link>
            </div>

            <div className="grid grid-cols-1 sm:grid-cols-2 gap-4 text-xs">
              <div className="p-4 bg-[#FFFFFF] border border-[#E5E5E5] rounded space-y-1">
                <span className="text-[#888888] block text-[11px]">Calculated Milestone 1 Payout Share</span>
                <span className="text-xl font-semibold text-[#000000]">₹6,071.43</span>
                <span className="text-[#666666] block text-[11px]">Derived from ₹10,000 student pool × 60.714% weight</span>
              </div>

              <div className="p-4 bg-[#FFFFFF] border border-[#E5E5E5] rounded space-y-1">
                <span className="text-[#888888] block text-[11px]">Issued Verifiable Credentials</span>
                <span className="text-sm font-semibold text-[#000000]">Academic Co-Authorship & Reputation Badge</span>
                <span className="text-[#666666] block text-[11px]">Signed & recorded on audit hash ledger</span>
              </div>
            </div>
          </div>

          {/* Section 4: Student Activity Feed */}
          <div className="space-y-4">
            <h2 className="text-lg font-medium text-[#000000] border-b border-[#E5E5E5] pb-3">
              MY ACTIVITY LOG
            </h2>

            <div className="space-y-3 font-mono text-xs">
              <div className="flex items-center gap-6 py-2 border-b border-[#E5E5E5]">
                <span className="text-[#888888] w-14 shrink-0">09:42</span>
                <span className="font-medium text-[#000000] flex-1">Signed Research Charter v1.0</span>
                <span className="text-[#666666] hidden sm:inline">Cryptographic signature hash generated</span>
              </div>
              <div className="flex items-center gap-6 py-2 border-b border-[#E5E5E5]">
                <span className="text-[#888888] w-14 shrink-0">09:31</span>
                <span className="font-medium text-[#000000] flex-1">Submitted Pre-processing Code Script</span>
                <span className="text-[#666666] hidden sm:inline">Artifact hash registered to sequence #3</span>
              </div>
            </div>
          </div>
        </>
      )}

      {/* ------------------------------------------------------------- */}
      {/* ADMIN PERSONA DASHBOARD                                       */}
      {/* ------------------------------------------------------------- */}
      {user.role === 'ADMIN' && (
        <>
          {/* Section 1: System Integrity Status */}
          <div className="space-y-4">
            <div className="flex items-center justify-between border-b border-[#E5E5E5] pb-3">
              <h2 className="text-lg font-medium text-[#000000]">SYSTEM INTEGRITY STATUS</h2>
              <span className="text-xs text-[#000000] font-semibold border border-[#000000] px-2 py-0.5 rounded">
                INTEGRITY VALID ✓
              </span>
            </div>

            <div className="p-5 bg-[#000000] text-[#FFFFFF] rounded space-y-2 text-xs">
              <div className="font-semibold text-sm">
                Global Cryptographic Hash-Chain Ledger
              </div>
              <p className="opacity-90 leading-relaxed">
                5 sequential transaction entries verified with unbroken SHA-256 hash pointers across all active projects.
              </p>
              <div className="pt-2">
                <Link
                  to="/admin/ledger"
                  className="px-4 py-2 bg-[#FFFFFF] text-[#000000] text-xs font-medium rounded hover:bg-[#F5F5F5] transition-colors inline-block"
                >
                  Open System Auditor & Tamper Control Panel →
                </Link>
              </div>
            </div>
          </div>

          {/* Section 2: Platform Projects Overview */}
          <div className="space-y-4">
            <div className="flex items-center justify-between border-b border-[#E5E5E5] pb-3">
              <h2 className="text-lg font-medium text-[#000000]">ALL PLATFORM PROJECTS</h2>
              <span className="text-xs text-[#888888]">2 Total</span>
            </div>

            <div className="divide-y divide-[#E5E5E5] border-t border-b border-[#E5E5E5]">
              <div className="py-4 flex items-center justify-between hover:bg-[#F5F5F5] px-2 transition-colors">
                <div>
                  <div className="font-semibold text-[#000000] text-sm">Low-cost detection of diabetic retinopathy</div>
                  <div className="text-xs text-[#666666]">Sponsor: MedVision Labs · Budget: ₹1,00,000 · Status: OPEN</div>
                </div>
                <Link to="/projects/p1111111-1111-1111-1111-111111111111" className="text-xs font-medium text-[#000000] hover:underline">
                  Inspect →
                </Link>
              </div>

              <div className="py-4 flex items-center justify-between hover:bg-[#F5F5F5] px-2 transition-colors">
                <div>
                  <div className="font-semibold text-[#000000] text-sm">Image Accessibility & Alt-Text Benchmark</div>
                  <div className="text-xs text-[#666666]">Sponsor: Dr. Ananya Rao · Knowledge Sharing · Status: OPEN</div>
                </div>
                <Link to="/projects/p2222222-2222-2222-2222-222222222222" className="text-xs font-medium text-[#000000] hover:underline">
                  Inspect →
                </Link>
              </div>
            </div>
          </div>

          {/* Section 3: Admin Transaction Audit Log */}
          <div className="space-y-4">
            <h2 className="text-lg font-medium text-[#000000] border-b border-[#E5E5E5] pb-3">
              SYSTEM TRANSACTION AUDIT LOG
            </h2>

            <div className="space-y-3 font-mono text-xs">
              <div className="flex items-center gap-6 py-2 border-b border-[#E5E5E5]">
                <span className="text-[#888888] w-14 shrink-0">09:42</span>
                <span className="font-medium text-[#000000] flex-1">CHARTER_ACCEPTED</span>
                <span className="text-[#666666] hidden sm:inline">Sequence #2 · Actor: u3333333-3333-3333-3333-333333333333</span>
              </div>
              <div className="flex items-center gap-6 py-2 border-b border-[#E5E5E5]">
                <span className="text-[#888888] w-14 shrink-0">09:31</span>
                <span className="font-medium text-[#000000] flex-1">CONTRIBUTION_SUBMITTED</span>
                <span className="text-[#666666] hidden sm:inline">Sequence #3 · SHA-256 registered</span>
              </div>
              <div className="flex items-center gap-6 py-2 border-b border-[#E5E5E5]">
                <span className="text-[#888888] w-14 shrink-0">09:18</span>
                <span className="font-medium text-[#000000] flex-1">EXPERT_REVIEW_COMPLETED</span>
                <span className="text-[#666666] hidden sm:inline">Sequence #4 · Decision: APPROVED</span>
              </div>
            </div>
          </div>
        </>
      )}
    </div>
  );
};
