# ProofResearch

> **From information to evidence. From evidence to proof.**  
> *Collaborative Research Ecosystem with Verifiable Provenance & Semantic Integrity*

---

## Overview

**ProofResearch** is a collaborative research platform designed to connect research sponsors, domain experts, students, and administrators into verified, access-controlled research teams.

It combines a **tamper-evident SHA-256 hash-chain ledger**, **role-based access control**, **explainable researcher matching**, a **deterministic fair reward engine**, and a **384-dimensional transformer semantic similarity engine** (`sentence-transformers/all-MiniLM-L6-v2` + Random Forest ensemble) to detect project overlap, novelty, and submission integrity.

> **"AI proposes. Humans approve. The ledger records."**

---

## Key Capabilities

1. **Tamper-Evident SHA-256 Hash-Chain Ledger**: Append-only provenance tracking for project actions, charter acceptances, contributions, and reward payouts with real-time integrity verification and broken-hash detection.
2. **Public vs. Confidential Separation**: Public summaries are open for discovery, while confidential research briefs remain restricted until explicit digital charter acceptance.
3. **ML Semantic Similarity & Integrity Engine (`ml/` + `backend/`)**:
   - Uses `sentence-transformers/all-MiniLM-L6-v2` (384-D embeddings) with chunked document cosine similarity and a multi-view Random Forest classifier (`ml/models/proofresearch-project-similarity/rf_classifier.pkl`).
   - Supports direct text comparison, candidate project ranking, and `.txt` / `.pdf` / `.docx` document upload analysis via FastAPI.
4. **Explainable Researcher Matching**: Transparent weighted scoring algorithm (Skills, Experience, Availability, Interest) with human-readable rationale.
5. **Deterministic Fair Reward Engine**: Rules-based allocation combining configurable milestone role splits and normalized contribution impact weights, plus full support for non-monetary projects (₹0 budget, co-authorship & credentials).

---

## Technology Stack

- **Frontend**: React 18, Vite, TypeScript, Tailwind CSS, Lucide React, Ethers.js
- **Backend API**: FastAPI, Uvicorn, Pydantic (`backend/app/main.py`)
- **ML Engine**: `sentence-transformers/all-MiniLM-L6-v2`, scikit-learn (`RandomForestClassifier`), NumPy, Pandas (`ml/`)
- **Database & Auth**: Supabase (PostgreSQL, Row Level Security, Edge Functions)
- **Testing**: Vitest (frontend/domain logic) & Python CLI / FastAPI evaluation scripts

---

## Project Structure

```text
ProofResearch-main/
├── src/                  # React + TypeScript frontend, services, and Vitest suites
├── backend/              # FastAPI semantic similarity & document-parsing API
│   └── app/
│       ├── main.py
│       └── services/
│           └── document_parser.py
├── ml/                   # 384-D MiniLM embedding service, RF classifier & benchmarks
│   ├── embedding_service.py
│   ├── classifier_service.py
│   ├── train_semantic_model.py
│   ├── evaluate_semantic_model.py
│   ├── test_similarity.py
│   ├── data/
│   └── models/proofresearch-project-similarity/
├── supabase/             # Supabase configuration and functions
├── package.json
└── .env.example
```

---

## Quick Start

### Prerequisites
- **Node.js** 18+ and **npm**
- **Python** 3.10+ (with `fastapi`, `uvicorn`, `sentence-transformers`, `scikit-learn`, `numpy`, `pandas`, `pypdf`, `python-docx`)

### 1. Install Frontend Dependencies
```bash
npm install
```

### 2. Configure Environment Variables
```bash
cp .env.example .env
```
Populate `VITE_SUPABASE_URL` and `VITE_SUPABASE_ANON_KEY` in `.env` (or run in local/offline fallback mode).

### 3. Run the Frontend
```bash
npm run dev
```

### 4. Run the ML Semantic Similarity Backend
```bash
uvicorn backend.app.main:app --host 127.0.0.1 --port 8000 --reload
```
Key endpoints:
- `GET /health` & `GET /similarity/health` — Engine health and loaded model metadata
- `GET /similarity/model` — Model configuration and classification thresholds
- `POST /similarity/analyze` — 384-D cosine + Random Forest similarity analysis
- `POST /similarity/analyze-upload` — Analyze uploaded `.txt`, `.pdf`, or `.docx` submissions
- `POST /similarity/find-similar-projects` — Rank candidate projects by semantic alignment

---

## Verification & Testing

### Frontend Tests & Production Build
```bash
npm test          # Runs 14 Vitest test files (125 tests)
npm run build     # TypeScript type-check (tsc) + Vite production build
```

### ML Model CLI & Benchmark
```bash
# Run pairwise similarity CLI
python3 ml/test_similarity.py \
  --text-a "AI-based diabetic retinopathy screening from retinal fundus images" \
  --text-b "Deep learning detection of diabetic eye disease in retinal scans"

# Run benchmark comparing Jaccard vs. Base MiniLM vs. MiniLM + Random Forest
python3 ml/evaluate_semantic_model.py
```

---

## Demo Accounts

| Role | Name | Email / Handle | Access |
|---|---|---|---|
| **Sponsor** | MedVision Labs | `sponsor@medvision.io` | Project posting, escrow funding, milestone approval |
| **Expert** | Dr. Ananya Rao | `ananya@research.edu` | Reviewer, peer assessment, dispute mediator |
| **Student** | Rahul Sharma | `rahul@student.edu` | Candidate, charter acceptance, workspace contributor |
| **Student** | Priya Patel | `priya@student.edu` | Candidate, contributor |
| **Admin** | System Admin | `admin@proofresearch.org` | Audit ledger, controlled integrity tamper test |
