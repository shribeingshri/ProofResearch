<p align="center">
  <img src="assets/hero-banner.jpg" alt="ProofResearch — Verifiable Collaborative Research & 384-D Semantic Integrity Platform" width="100%" />
</p>

<h1 align="center">ProofResearch</h1>

<p align="center">
  <strong>From information to evidence. From evidence to proof.</strong><br/>
  <em>Full-Stack Collaborative Research Platform with Tamper-Evident SHA-256 Provenance, Explainable Matching, and a 384-D Transformer Semantic Integrity Engine</em>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/React-18.3-61DAFB?style=flat-square&logo=react&logoColor=black" alt="React 18" />
  <img src="https://img.shields.io/badge/TypeScript-5.6-3178C6?style=flat-square&logo=typescript&logoColor=white" alt="TypeScript" />
  <img src="https://img.shields.io/badge/Vite-5.4-646CFF?style=flat-square&logo=vite&logoColor=white" alt="Vite" />
  <img src="https://img.shields.io/badge/FastAPI-Backend-009688?style=flat-square&logo=fastapi&logoColor=white" alt="FastAPI" />
  <img src="https://img.shields.io/badge/SentenceTransformers-all--MiniLM--L6--v2-FF6F00?style=flat-square" alt="MiniLM-L6-v2" />
  <img src="https://img.shields.io/badge/Scikit--Learn-Random%20Forest-F7931E?style=flat-square&logo=scikitlearn&logoColor=white" alt="Scikit-Learn" />
  <img src="https://img.shields.io/badge/Vitest-128%2F128%20Passing-6E9F18?style=flat-square&logo=vitest&logoColor=white" alt="Vitest Passing" />
</p>

---

## Executive Technical Summary

**ProofResearch** solves three critical trust gaps in distributed academic and industry-sponsored R&D:
1. **Unverifiable Provenance**: Every project creation, digital charter acceptance, escrow lock, contribution, and review is recorded in an **append-only SHA-256 hash-chain ledger** with real-time integrity verification and tamper detection.
2. **Confidential IP Leakage**: Public project discovery is decoupled from confidential technical briefs (`ProjectConfidential`), which remain gated behind explicit **Charter v1.0** acceptance and PostgreSQL Row-Level Security (RLS).
3. **Opaque Plagiarism & Overlap Detection**: A dedicated **FastAPI + PyTorch/SentenceTransformers ML microservice** computes **384-dimensional semantic embeddings** (`all-MiniLM-L6-v2`) with sliding-window chunking and a **6-feature Random Forest ensemble** to detect conceptual overlap even when surface wording is paraphrased.

> **Core Engineering Principle:** *"AI proposes. Humans approve. The ledger records."*

---

## System Architecture

<p align="center">
  <img src="assets/system-architecture.jpg" alt="ProofResearch Three-Layer Architecture" width="100%" />
</p>

```mermaid
flowchart LR
    subgraph Client["1. Client Layer (React 18 + TypeScript + Vite)"]
        UI["Workspace, Matching & Ledger UI"]
        Auth["AuthService (Supabase + Offline Fallback)"]
        Hash["Client SHA-256 Hash-Chain Verifier"]
    end

    subgraph ML["2. ML Semantic Integrity API (FastAPI + Uvicorn)"]
        API["REST Endpoints (/similarity/*)"]
        Parser["Document Parser (.txt, .pdf, .docx)"]
        Embed["all-MiniLM-L6-v2 (384-D Normalized Embeddings)"]
        RF["Random Forest Multi-View Ensemble"]
    end

    subgraph Data["3. Persistence & Governance Layer"]
        PG["Supabase PostgreSQL + RLS Policies"]
        Ledger["Append-Only SHA-256 Ledger"]
        Novelty["External Novelty Adapters (arXiv, OpenAlex, Crossref)"]
    end

    UI --> Auth
    UI --> Hash
    UI -->|JSON / Multipart Upload| API
    API --> Parser --> Embed --> RF
    UI --> PG
    Hash --> Ledger
    UI --> Novelty
```

---

## ML Semantic Similarity & Integrity Engine (`ml/` + `backend/`)

Traditional keyword/Jaccard matching fails when a submission paraphrases an existing project. ProofResearch implements a **two-stage neural + classical ML pipeline**:

### Stage 1: Chunked 384-D Transformer Embeddings (`ml/embedding_service.py`)
- **Model**: `sentence-transformers/all-MiniLM-L6-v2` (loaded once into memory at startup; `EMBEDDING_DIM = 384`).
- **Sliding-Window Chunking**: Long documents are split into `350`-word chunks with `50`-word overlap (`extract_chunks`) to prevent transformer token truncation.
- **L2-Normalized Mean Pooling & Caching**: Chunk embeddings are mean-pooled, L2-normalized, and cached in-memory keyed by `(SHA-256(text), MODEL_VERSION)`.
- **Granular Metrics**: Computes overall document `cosine_similarity`, `max_chunk_similarity`, and `avg_chunk_similarity`.

### Stage 2: Multi-View Random Forest Ensemble (`ml/classifier_service.py`)
Extracts **6 canonical semantic alignment features** across structured project views:
- `full_project_cosine`
- `title_cosine`
- `problem_cosine`
- `methodology_cosine`
- `technology_cosine`
- `domain_cosine`

The pre-trained `RandomForestClassifier` (`ml/models/proofresearch-project-similarity/rf_classifier.pkl`) outputs a calibrated relationship probability, maps it to a risk tier (`LOW`, `MODERATE`, `HIGH`, `VERY_HIGH`), and flags `review_required = True` for `>= 40%`.

### Observed Benchmark (`ml/evaluate_semantic_model.py`)
Evaluated on the curated `ml/data/projects.csv` & `ml/data/project_pairs.csv` benchmark:

| Method | Accuracy | Precision | Recall | F1 Score |
|---|---:|---:|---:|---:|
| **Old Token / Jaccard Similarity** | `0.8000` | `0.0000` | `0.0000` | `0.0000` |
| **Base MiniLM Cosine Similarity** | `0.8667` | `1.0000` | `0.3333` | `0.5000` |
| **MiniLM + Random Forest Ensemble** | **`0.9333`** | **`1.0000`** | **`0.6667`** | **`0.8000`** |

---

## FastAPI Backend Reference (`backend/app/main.py`)

Start the ML API server:
```bash
uvicorn backend.app.main:app --host 127.0.0.1 --port 8000 --reload
```

| Endpoint | Method | Purpose |
|---|---|---|
| `/health`, `/similarity/health` | `GET` | Service status, loaded model name, version, and embedding dimension |
| `/similarity/model` | `GET` | Scoring architecture and risk-tier thresholds |
| `/similarity/analyze` | `POST` | Pairwise 384-D cosine + Random Forest analysis with SHA-256 hashes |
| `/similarity/analyze-upload` | `POST` | Multipart upload analysis for `.txt`, `.pdf` (`pypdf`), and `.docx` (`python-docx`) |
| `/similarity/find-similar-projects` | `POST` | Ranks candidate projects by multi-view semantic alignment |

<details>
<summary><strong>Example Request & Response: <code>POST /similarity/analyze</code></strong></summary>

```bash
curl -X POST http://127.0.0.1:8000/similarity/analyze \
  -H "Content-Type: application/json" \
  -d '{
    "reference_text": "AI-based diabetic retinopathy screening from retinal fundus images using CNNs",
    "submission_text": "Deep learning detection of diabetic eye disease in retinal scans"
  }'
```

```json
{
  "model": {
    "name": "sentence-transformers/all-MiniLM-L6-v2",
    "version": "proofresearch-semantic-v1",
    "embedding_dimension": 384
  },
  "similarity": {
    "cosine": 0.7744,
    "percentage": 77.44
  },
  "machine_learning": {
    "relationship_probability": 0.99,
    "probability_percentage": 99.0
  },
  "classification": "VERY_HIGH",
  "review": {
    "required": true,
    "status": "PENDING"
  }
}
```
</details>

---

## Cryptographic Ledger, Matching & Reward Engines

### 1. Tamper-Evident SHA-256 Hash Chain (`src/lib/hash.ts` & `src/services/ledgerService.ts`)
Each ledger entry links deterministically to the previous entry:

$$H_n = \text{SHA-256}(H_{n-1} \parallel \text{actor\_id} \parallel \text{action} \parallel \text{entity\_type} \parallel \text{entity\_id} \parallel \text{JSON(payload)} \parallel \text{timestamp})$$

```mermaid
sequenceDiagram
    participant U as Contributor / Sponsor
    participant L as LedgerService
    participant V as Integrity Verifier

    U->>L: Submit Deliverable / Fund Escrow
    L->>L: Compute SHA-256(prevHash + payload + timestamp)
    L-->>U: Append Immutable Entry (seq N)
    V->>L: Recompute Chain from GENESIS_PROOF_RESEARCH_2026
    alt All hashes match
        L-->>V: Status: VALID
    else Any payload/hash modified
        L-->>V: Alert: HASH CHAIN BROKEN at seq K
    end
```

### 2. Explainable Researcher Matching
Candidates are scored transparently with human-readable rationale:
- **Skills Fit**: `50%`
- **Experience**: `20%`
- **Availability**: `20%`
- **Research Interest**: `10%`

### 3. Deterministic Fair Reward Engine
- Configurable Charter-locked splits (default: **Student Pool 40%**, **Expert 30%**, **Reserve 15%**, **Platform 10%**, **AI Reserve 5%**).
- Student pool is distributed proportionally by normalized expert-reviewed impact scores ($1\text{--}10$), with Charter version immutability (`v1.0` preserved even if `v2.0` is published) and full support for `₹0` non-monetary credential/co-authorship projects.

---

## Pre-Seeded Portfolio Data (`src/data/mockData.ts`)

Out of the box (in both Supabase mode and zero-config local fallback mode), the platform is pre-populated with **5 industry-relevant R&D projects** across healthcare, fintech, cybersecurity, climate tech, and accessibility:

| Project | Domain | Model | Budget |
|---|---|---|---|
| **Low-cost detection of diabetic retinopathy from fundus images on edge devices** | Healthcare AI / Edge ML | `FUNDED` | ₹1,00,000 |
| **Real-Time Graph Neural Network Fraud Detection for Instant Payment Rails** | FinTech & Graph ML | `FUNDED` | ₹1,50,000 |
| **Zero-Day Network Intrusion Detection Using Deep Packet Autoencoders** | Cybersecurity | `FUNDED` | ₹1,20,000 |
| **Open Research: Image Accessibility & Alt-Text Benchmark** | Vision-Language / A11y | `KNOWLEDGE_SHARING` | ₹0 (Co-authorship) |
| **Multi-Spectral Satellite Segmentation for Urban Heat & Deforestation** | Climate / Geospatial AI | `KNOWLEDGE_SHARING` | ₹0 (Open Benchmark) |

---

## Demo Walkthrough Video

> **Tip for GitHub Showcase:** Drag and drop a screen-recording `.mp4` (or `.gif`) of the 5-minute end-to-end flow directly into this section on GitHub's web editor to render an inline video player:
>
> 1. **Sign In** via one of the pre-seeded personas (`sponsor@medvision.io`, `ananya@research.edu`, `rahul@student.edu`, `admin@proofresearch.org`).
> 2. **Scope & Match**: Review AI-generated milestones and explainable candidate match scores.
> 3. **Charter & Escrow**: Accept Charter v1.0 to unlock the confidential brief and fund Milestone 1.
> 4. **Semantic Integrity Check**: Submit a deliverable and trigger the 384-D MiniLM + Random Forest similarity audit.
> 5. **Ledger Tamper Test**: Verify `VALID` chain status, trigger a controlled tamper test in Admin, and observe real-time `HASH CHAIN BROKEN` detection.

---

## Quick Start & Verification

### 1. Frontend Setup & Build
```bash
npm install
cp .env.example .env   # Optional: runs in offline demo mode if Supabase keys are omitted
npm run dev            # Starts Vite dev server
```

### 2. Run Full Test Suite & Type-Check
```bash
npm test               # 15 Vitest files, 128 tests (Ledger, Security, Rewards, Auth, ML Fallback)
npm run build          # TypeScript check (tsc) + Vite production bundle
```

### 3. Run ML CLI & Benchmark
```bash
python3 ml/test_similarity.py \
  --text-a "AI-based diabetic retinopathy screening from retinal fundus images using CNNs" \
  --text-b "Deep learning detection of diabetic eye disease in retinal scans"

python3 ml/evaluate_semantic_model.py
```

---

## Demo Accounts

| Role | Name | Email | Password (Demo / Supabase) | Access |
|---|---|---|---|---|
| **Sponsor** | MedVision Labs (Dr. Vikram Seth) | `sponsor@medvision.io` | `Password123!` | Post projects, fund escrow, approve milestones |
| **Expert** | Dr. Ananya Rao | `ananya@research.edu` | `Password123!` | Peer review, impact scoring, dispute mediation |
| **Student** | Rahul Sharma | `rahul@student.edu` | `Password123!` | Charter acceptance, workspace submissions |
| **Student** | Priya Patel | `priya@student.edu` | `Password123!` | Dataset annotations, co-contributor |
| **Admin** | System Admin | `admin@proofresearch.org` | `Password123!` | Ledger audit, controlled tamper verification |
