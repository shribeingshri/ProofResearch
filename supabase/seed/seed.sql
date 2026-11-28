-- Supabase Master Seed SQL Script: seed.sql
-- ProofResearch Hackathon Complete Seed Data Across All 14 Application Tables

-- 1. Insert into auth.users (Supabase Identity)
INSERT INTO auth.users (id, instance_id, email, encrypted_password, email_confirmed_at, raw_app_meta_data, raw_user_meta_data, created_at, updated_at, role, aud) VALUES
('u1111111-1111-1111-1111-111111111111', '00000000-0000-0000-0000-000000000000', 'sponsor@medvision.io', crypt('Password123!', gen_salt('bf')), NOW(), '{"provider":"email","providers":["email"]}', '{"full_name":"MedVision Labs (Dr. Vikram Seth)","role":"SPONSOR","institution":"MedVision AI Research Institute"}', NOW(), NOW(), 'authenticated', 'authenticated'),
('u2222222-2222-2222-2222-222222222222', '00000000-0000-0000-0000-000000000000', 'ananya@research.edu', crypt('Password123!', gen_salt('bf')), NOW(), '{"provider":"email","providers":["email"]}', '{"full_name":"Dr. Ananya Rao","role":"EXPERT","institution":"IIT Department of Computer Science"}', NOW(), NOW(), 'authenticated', 'authenticated'),
('u3333333-3333-3333-3333-333333333333', '00000000-0000-0000-0000-000000000000', 'rahul@student.edu', crypt('Password123!', gen_salt('bf')), NOW(), '{"provider":"email","providers":["email"]}', '{"full_name":"Rahul Sharma","role":"STUDENT","institution":"National Institute of Technology"}', NOW(), NOW(), 'authenticated', 'authenticated'),
('u4444444-4444-4444-4444-444444444444', '00000000-0000-0000-0000-000000000000', 'priya@student.edu', crypt('Password123!', gen_salt('bf')), NOW(), '{"provider":"email","providers":["email"]}', '{"full_name":"Priya Patel","role":"STUDENT","institution":"Bits Pilani AI Research Club"}', NOW(), NOW(), 'authenticated', 'authenticated'),
('u9999999-9999-9999-9999-999999999999', '00000000-0000-0000-0000-000000000000', 'admin@proofresearch.org', crypt('Password123!', gen_salt('bf')), NOW(), '{"provider":"email","providers":["email"]}', '{"full_name":"System Admin","role":"ADMIN","institution":"ProofResearch Governance Board"}', NOW(), NOW(), 'authenticated', 'authenticated')
ON CONFLICT (id) DO NOTHING;

-- 2. Insert into public.users
INSERT INTO public.users (id, email, full_name, role, institution, avatar_url) VALUES
('u1111111-1111-1111-1111-111111111111', 'sponsor@medvision.io', 'MedVision Labs (Dr. Vikram Seth)', 'SPONSOR', 'MedVision AI Research Institute', 'https://api.dicebear.com/7.x/bottts/svg?seed=medvision'),
('u2222222-2222-2222-2222-222222222222', 'ananya@research.edu', 'Dr. Ananya Rao', 'EXPERT', 'IIT Department of Computer Science', 'https://api.dicebear.com/7.x/avataaars/svg?seed=ananya'),
('u3333333-3333-3333-3333-333333333333', 'rahul@student.edu', 'Rahul Sharma', 'STUDENT', 'National Institute of Technology', 'https://api.dicebear.com/7.x/avataaars/svg?seed=rahul'),
('u4444444-4444-4444-4444-444444444444', 'priya@student.edu', 'Priya Patel', 'STUDENT', 'Bits Pilani AI Research Club', 'https://api.dicebear.com/7.x/avataaars/svg?seed=priya'),
('u9999999-9999-9999-9999-999999999999', 'admin@proofresearch.org', 'System Admin', 'ADMIN', 'ProofResearch Governance Board', 'https://api.dicebear.com/7.x/bottts/svg?seed=admin')
ON CONFLICT (id) DO UPDATE SET email = EXCLUDED.email, full_name = EXCLUDED.full_name;

-- 3. Candidate Profiles
INSERT INTO public.candidate_profiles (id, user_id, skills, experience_score, availability_score, research_interest, verification_level) VALUES
('c3333333-3333-3333-3333-333333333333', 'u3333333-3333-3333-3333-333333333333', ARRAY['Computer Vision', 'PyTorch', 'Edge ML', 'OpenCV', 'Python'], 85.00, 90.00, 'Diabetic Retinopathy & Edge AI Optimization', 'VERIFIED'),
('c4444444-4444-4444-4444-444444444444', 'u4444444-4444-4444-4444-444444444444', ARRAY['Data Preprocessing', 'TensorFlow', 'Image Segmentation'], 78.00, 85.00, 'Medical Image Segmentation & Accessibility', 'VERIFIED')
ON CONFLICT (user_id) DO NOTHING;

-- 4. Projects
INSERT INTO public.projects (id, title, public_summary, engagement_model, budget, currency, status, created_by, confidentiality_level) VALUES
('p1111111-1111-1111-1111-111111111111', 'Low-cost detection of diabetic retinopathy from fundus images on edge devices', 'Developing a lightweight deep learning pipeline capable of running inference on low-power edge hardware (Raspberry Pi / Jetson Nano) to detect diabetic retinopathy stage from raw fundus images in rural healthcare clinics.', 'FUNDED', 100000.00, 'INR', 'OPEN', 'u1111111-1111-1111-1111-111111111111', 'HIGH'),
('p2222222-2222-2222-2222-222222222222', 'Open Research: Image Accessibility & Alt-Text Benchmark', 'Open collaborative initiative to benchmark vision-language models on scientific paper diagrams for screen reader accessibility.', 'KNOWLEDGE_SHARING', 0.00, 'INR', 'OPEN', 'u2222222-2222-2222-2222-222222222222', 'PUBLIC')
ON CONFLICT (id) DO NOTHING;

-- 5. Project Confidential
INSERT INTO public.project_confidential (id, project_id, confidential_brief) VALUES
('b1111111-1111-1111-1111-111111111111', 'p1111111-1111-1111-1111-111111111111', 'CONTAINS PROPRIETARY CLINICAL DATASET RESTRICTIONS: Raw fundus images obtained under MedVision IRB #2025-DR-90. Pre-processing scripts must apply CLAHE contrast enhancement and resize to 224x224 before MobileNetV3 int8 quantization. Output model binary must remain under 12MB.'),
('b2222222-2222-2222-2222-222222222222', 'p2222222-2222-2222-2222-222222222222', 'Open repository under Creative Commons CC-BY 4.0. Contributor guidelines require markdown documentation for chart labels and semantic SVG annotations.')
ON CONFLICT (project_id) DO NOTHING;

-- 6. Charters
INSERT INTO public.charters (id, project_id, version, status, engagement_model, reward_terms, scope, deliverables, acceptance_criteria, ip_terms, publication_terms, confidentiality_terms, credit_terms, exit_terms, dispute_terms, commercialisation_terms) VALUES
('ch111111-1111-1111-1111-111111111111', 'p1111111-1111-1111-1111-111111111111', 'v1.0', 'ACTIVE', 'FUNDED', '{"expert_share":0.30,"student_pool":0.40,"ai_reserve":0.05,"platform":0.10,"reserve":0.15}', 'Build edge DR detection model pipeline.', ARRAY['Pre-processed Fundus Dataset', 'Quantized TFLite Model Binary (<12MB)'], 'Model accuracy > 88% on test split.', 'Sponsor retains commercial IP; Student retains attribution.', 'arXiv co-authorship granted to primary student contributor.', 'Raw clinical images must not leave project workspace environment.', 'Credit attributed according to reviewed impact score.', 'Pro-rata reward retained for accepted past milestones.', 'Binding expert arbitration by assigned domain expert.', 'Commercial revenue grants 5% royalty pool to student contributors.')
ON CONFLICT (project_id, version) DO NOTHING;

-- 7. Project Memberships
INSERT INTO public.project_members (id, project_id, user_id, role, status, charter_version_accepted, engagement_acknowledged) VALUES
('pm111111-1111-1111-1111-111111111111', 'p1111111-1111-1111-1111-111111111111', 'u3333333-3333-3333-3333-333333333333', 'STUDENT', 'ACCEPTED', 'v1.0', TRUE),
('pm222222-2222-2222-2222-222222222222', 'p1111111-1111-1111-1111-111111111111', 'u4444444-4444-4444-4444-444444444444', 'STUDENT', 'ACCEPTED', 'v1.0', TRUE),
('pm333333-3333-3333-3333-333333333333', 'p1111111-1111-1111-1111-111111111111', 'u2222222-2222-2222-2222-222222222222', 'EXPERT', 'ACCEPTED', 'v1.0', TRUE)
ON CONFLICT (project_id, user_id) DO NOTHING;

-- 8. Milestones
INSERT INTO public.milestones (id, project_id, title, description, budget, due_date, status) VALUES
('m1111111-1111-1111-1111-111111111111', 'p1111111-1111-1111-1111-111111111111', 'Milestone 1: Dataset Preprocessing & Contrast Enhancement', 'Apply CLAHE contrast enhancement and resize raw fundus images to 224x224 standardized tensors.', 25000.00, '2026-10-15T00:00:00.000Z', 'AWAITING_REVIEW'),
('m2222222-2222-2222-2222-222222222222', 'p1111111-1111-1111-1111-111111111111', 'Milestone 2: INT8 Quantized MobileNetV3 Model Binary', 'Train MobileNetV3 and quantize to INT8 TFLite binary under 12MB target.', 25000.00, '2026-10-30T00:00:00.000Z', 'IN_PROGRESS'),
('m3333333-3333-3333-3333-333333333333', 'p1111111-1111-1111-1111-111111111111', 'Milestone 3: Edge Hardware Benchmarking & Latency Analysis', 'Benchmark inference latency on Jetson Nano and Raspberry Pi 4.', 25000.00, '2026-11-15T00:00:00.000Z', 'OPEN'),
('m4444444-4444-4444-4444-444444444444', 'p1111111-1111-1111-1111-111111111111', 'Milestone 4: Paper Draft & arXiv Submission', 'Draft open paper manuscript and upload to arXiv preprint repository.', 25000.00, '2026-11-30T00:00:00.000Z', 'OPEN')
ON CONFLICT (id) DO NOTHING;

-- 9. Contributions
INSERT INTO public.contributions (id, project_id, milestone_id, user_id, title, description, artifact_url, artifact_hash, human_owner_id, ai_assisted, ai_disclosure, reviewed_impact, status) VALUES
('ct111111-1111-1111-1111-111111111111', 'p1111111-1111-1111-1111-111111111111', 'm1111111-1111-1111-1111-111111111111', 'u3333333-3333-3333-3333-333333333333', 'CLAHE Preprocessing & Tensor Normalization Pipeline', 'Implemented opencv CLAHE pipeline with 224x224 tensor resize. Validated against 1,200 fundus images.', 'https://github.com/proofresearch/dr-edge/tree/main/preprocessing', 'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855', 'u3333333-3333-3333-3333-333333333333', TRUE, '{"mode":"PREDOMINANT","summary":"AI generated matrix contrast loop; human verified clinical boundaries"}', 8.50, 'ACCEPTED'),
('ct222222-2222-2222-2222-222222222222', 'p1111111-1111-1111-1111-111111111111', 'm1111111-1111-1111-1111-111111111111', 'u4444444-4444-4444-4444-444444444444', 'Data Augmentation & Stratified Train/Val Split', 'Created 80/20 stratified split script with synthetic rotation augmentation.', 'https://github.com/proofresearch/dr-edge/tree/main/dataset_split', '8f4e5a9b0c2d3e4f5a6b7c8d9e0f1a2b3c4d5e6f7a8b9c0d1e2f3a4b5c6d7e8f', 'u4444444-4444-4444-4444-444444444444', FALSE, NULL, 7.50, 'ACCEPTED')
ON CONFLICT (id) DO NOTHING;

-- 10. Matching Results
INSERT INTO public.matching_results (id, project_id, candidate_id, match_score, match_reason, coi_status) VALUES
('mr111111-1111-1111-1111-111111111111', 'p1111111-1111-1111-1111-111111111111', 'c3333333-3333-3333-3333-333333333333', 92.50, 'Strong background in Computer Vision, PyTorch, and Edge AI optimization.', 'NONE'),
('mr222222-2222-2222-2222-222222222222', 'p1111111-1111-1111-1111-111111111111', 'c4444444-4444-4444-4444-444444444444', 84.00, 'Relevant skills in medical image preprocessing and segmentation datasets.', 'NONE')
ON CONFLICT (id) DO NOTHING;

-- 11. Escrow Accounts
INSERT INTO public.escrow_accounts (id, project_id, total_budget, locked_amount, released_amount, status) VALUES
('e1111111-1111-1111-1111-111111111111', 'p1111111-1111-1111-1111-111111111111', 100000.00, 25000.00, 0.00, 'FUNDED')
ON CONFLICT (id) DO NOTHING;

-- 12. Reward Allocations
INSERT INTO public.reward_allocations (id, project_id, milestone_id, user_id, amount, share_percentage, reviewed_impact, status) VALUES
('r1111111-1111-1111-1111-111111111111', 'p1111111-1111-1111-1111-111111111111', 'm1111111-1111-1111-1111-111111111111', 'u3333333-3333-3333-3333-333333333333', 6071.43, 60.71, 8.50, 'ALLOCATED'),
('r2222222-2222-2222-2222-222222222222', 'p1111111-1111-1111-1111-111111111111', 'm1111111-1111-1111-1111-111111111111', 'u4444444-4444-4444-4444-444444444444', 3928.57, 39.29, 7.50, 'ALLOCATED')
ON CONFLICT (id) DO NOTHING;

-- 13. Milestone Disputes
INSERT INTO public.milestone_disputes (id, project_id, milestone_id, filed_by, reason, failed_criteria, evidence_hashes, status) VALUES
('d1111111-1111-1111-1111-111111111111', 'p1111111-1111-1111-1111-111111111111', 'm1111111-1111-1111-1111-111111111111', 'u3333333-3333-3333-3333-333333333333', 'Submitted CLAHE scripts satisfy tensor criteria.', ARRAY['Validation contrast results attached'], ARRAY['e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855'], 'PENDING')
ON CONFLICT (id) DO NOTHING;

-- 14. AI Actions
INSERT INTO public.ai_actions (id, project_id, action_type, agent_name, payload, status) VALUES
('ai111111-1111-1111-1111-111111111111', 'p1111111-1111-1111-1111-111111111111', 'PROPOSE_SCOPING', 'ScopingAgent', '{"scope":"INT8 MobileNetV3 Quantization","confidence":0.94}', 'PROPOSED')
ON CONFLICT (id) DO NOTHING;

-- 15. Research Novelty Results
INSERT INTO public.research_novelty_results (id, project_id, query_title, overall_similarity, sources_checked, status) VALUES
('n1111111-1111-1111-1111-111111111111', 'p1111111-1111-1111-1111-111111111111', 'Low-cost detection of diabetic retinopathy from fundus images on edge devices', 0.32, '{"ProofResearch":true,"OpenAlex":true,"Crossref":true,"NDLI":true,"arXiv":true}', 'COMPLETED')
ON CONFLICT (id) DO NOTHING;

-- 16. Commercialisation Events
INSERT INTO public.commercialisation_events (id, project_id, declared_by, status, royalty_pool) VALUES
('cm111111-1111-1111-1111-111111111111', 'p1111111-1111-1111-1111-111111111111', 'u1111111-1111-1111-1111-111111111111', 'COMMERCIALISED', 50000.00)
ON CONFLICT (id) DO NOTHING;

-- 17. Guardian Consents
INSERT INTO public.guardian_consents (id, user_id, is_minor, guardian_name, status) VALUES
('g4444444-4444-4444-4444-444444444444', 'u4444444-4444-4444-4444-444444444444', TRUE, 'Ramesh Patel', 'VERIFIED')
ON CONFLICT (user_id) DO NOTHING;

-- 18. Project Ledger
INSERT INTO public.project_ledger (id, project_id, sequence_number, event_type, payload, previous_hash, current_hash) VALUES
('l1111111-1111-1111-1111-111111111111', 'p1111111-1111-1111-1111-111111111111', 1, 'PROJECT_CREATED', '{"title":"Low-cost DR Detection"}', '0', 'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855'),
('l2222222-2222-2222-2222-222222222222', 'p1111111-1111-1111-1111-111111111111', 2, 'CHARTER_PUBLISHED', '{"version":"v1.0"}', 'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855', '8f4e5a9b0c2d3e4f5a6b7c8d9e0f1a2b3c4d5e6f7a8b9c0d1e2f3a4b5c6d7e8f')
ON CONFLICT (id) DO NOTHING;
