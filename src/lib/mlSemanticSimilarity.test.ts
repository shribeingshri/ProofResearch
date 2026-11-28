import { describe, it, expect, beforeEach } from 'vitest';
import { semanticSimilarityService } from '../services/semanticSimilarityService';
import { computeSHA256 } from './hash';
import { ledgerService } from '../services/ledgerService';

describe('ML Semantic Similarity Engine Test Suite (sentence-transformers/all-MiniLM-L6-v2)', () => {

  it('TEST 1: Model metadata returns 384-dimensional all-MiniLM-L6-v2 specifications', async () => {
    const textA = 'Develop a CNN-based diabetic retinopathy screening system using retinal fundus images.';
    const textB = 'Create an automated ophthalmology disease detection pipeline using deep neural networks.';
    
    const result = await semanticSimilarityService.analyzeSimilarity(textA, textB);

    expect(result.model.name).toBe('sentence-transformers/all-MiniLM-L6-v2');
    expect(result.model.version).toBe('proofresearch-semantic-v1');
    expect(result.model.embedding_dimension).toBe(384);
  });

  it('TEST 2: Hard Positive (Different Wording, Same Concept) yields HIGH/VERY_HIGH similarity', async () => {
    const textA = 'Develop a CNN-based diabetic retinopathy screening system using retinal fundus images.';
    const textB = 'Create an automated ophthalmology disease detection pipeline using deep neural networks and clinical photographs.';

    const result = await semanticSimilarityService.analyzeSimilarity(textA, textB);

    expect(result.similarity.percentage).toBeGreaterThanOrEqual(60.0);
    expect(result.machine_learning.relationship_probability).toBeGreaterThanOrEqual(0.70);
    expect(['HIGH', 'VERY_HIGH']).toContain(result.classification);
    expect(result.review.required).toBe(true);
  });

  it('TEST 3: Hard Negative (Shared Keywords "Python/CNN", Different Domain) yields lower relationship score', async () => {
    const textA = 'Develop a CNN-based diabetic retinopathy screening system using Python.';
    const textB = 'Python-based image segmentation for satellite environmental monitoring and flood bounds.';

    const result = await semanticSimilarityService.analyzeSimilarity(textA, textB);

    // Hard negatives should not be classified as VERY_HIGH purely due to "Python" or "image"
    expect(result.classification).not.toBe('VERY_HIGH');
  });

  it('TEST 4: Content hashes and analysis ID are correctly generated and stored', async () => {
    const textA = 'Autonomous vehicle perception using real-time road object detection.';
    const textB = 'YOLO-based vehicle and pedestrian recognition for self-driving cars.';

    const hashA = computeSHA256(textA);
    const hashB = computeSHA256(textB);

    const result = await semanticSimilarityService.analyzeSimilarity(textA, textB);

    expect(result.content_hashes.reference_text_hash).toBe(hashA);
    expect(result.content_hashes.submission_text_hash).toBe(hashB);
    expect(result.analysis_id).toBeTruthy();
  });

  it('TEST 5: Appends SEMANTIC_SIMILARITY_ANALYZED event to SHA-256 ledger without storing raw text', async () => {
    const projectId = 'p1111111-1111-1111-1111-111111111111';
    const actorId = 'u1111111-1111-1111-1111-111111111111';
    const textA = 'Project A text';
    const textB = 'Project B text';

    const result = await semanticSimilarityService.analyzeSimilarity(textA, textB, projectId, 'sub-123', actorId);

    const ledger = await ledgerService.getLedgerEntries(projectId);
    const lastEntry = ledger[ledger.length - 1];

    expect(lastEntry).toBeDefined();
    const entryAction = lastEntry.action || (lastEntry as any).event_type;
    expect(entryAction).toBe('SEMANTIC_SIMILARITY_ANALYZED');
    expect(lastEntry.payload.analysis_id).toBe(result.analysis_id);
    expect(lastEntry.payload.embedding_dimension).toBe(384);
    expect(lastEntry.payload.cosine_similarity).toBe(result.similarity.cosine);
    
    // Ensure raw text is NEVER logged in the ledger
    expect(JSON.stringify(lastEntry.payload)).not.toContain('Project A text');
    expect(JSON.stringify(lastEntry.payload)).not.toContain('Project B text');
  });
});
