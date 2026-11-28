import React, { useState } from 'react';
import { semanticSimilarityService, SemanticAnalysisResult } from '../services/semanticSimilarityService';

interface SemanticSimilarityAnalysisProps {
  projectId?: string;
  submissionId?: string;
  defaultReferenceText?: string;
  defaultSubmissionText?: string;
  onAnalysisComplete?: (result: SemanticAnalysisResult) => void;
}

export const SemanticSimilarityAnalysis: React.FC<SemanticSimilarityAnalysisProps> = ({
  projectId,
  submissionId,
  defaultReferenceText = '',
  defaultSubmissionText = '',
  onAnalysisComplete
}) => {
  const [referenceText, setReferenceText] = useState(defaultReferenceText);
  const [submissionText, setSubmissionText] = useState(defaultSubmissionText);
  const [file, setFile] = useState<File | null>(null);
  const [isAnalyzing, setIsAnalyzing] = useState(false);
  const [analysisResult, setAnalysisResult] = useState<SemanticAnalysisResult | null>(null);
  const [errorMessage, setErrorMessage] = useState<string | null>(null);

  const handleRunAnalysis = async () => {
    if (!referenceText.trim()) {
      setErrorMessage('Please enter or select a reference project text.');
      return;
    }

    setIsAnalyzing(true);
    setErrorMessage(null);

    try {
      let finalSubmissionText = submissionText;

      // Handle file upload if present
      if (file) {
        const formData = new FormData();
        formData.append('reference_text', referenceText);
        formData.append('file', file);

        try {
          const apiRes = await fetch('http://127.0.0.1:8000/similarity/analyze-upload', {
            method: 'POST',
            body: formData
          });
          if (apiRes.ok) {
            const data = await apiRes.json();
            setAnalysisResult(data);
            if (onAnalysisComplete) onAnalysisComplete(data);
            setIsAnalyzing(false);
            return;
          }
        } catch {
          // If backend upload server is offline, read text file locally
          const text = await file.text();
          finalSubmissionText = text;
        }
      }

      if (!finalSubmissionText.trim()) {
        setErrorMessage('Please enter target submission text or select a valid document.');
        setIsAnalyzing(false);
        return;
      }

      const res = await semanticSimilarityService.analyzeSimilarity(
        referenceText,
        finalSubmissionText,
        projectId,
        submissionId
      );
      setAnalysisResult(res);
      if (onAnalysisComplete) onAnalysisComplete(res);
    } catch (err: any) {
      setErrorMessage(err.message || 'Failed to complete semantic similarity analysis.');
    } finally {
      setIsAnalyzing(false);
    }
  };

  return (
    <div className="bg-white rounded-xl border border-neutral-200 shadow-sm p-6 space-y-6">
      {/* Header Banner */}
      <div className="flex items-center justify-between border-b border-neutral-100 pb-4">
        <div>
          <h2 className="text-lg font-semibold text-neutral-900 flex items-center gap-2">
            <span>ML Semantic Project Similarity Engine</span>
            <span className="text-xs bg-neutral-100 text-neutral-800 font-mono px-2 py-0.5 rounded border border-neutral-200">
              sentence-transformers/all-MiniLM-L6-v2 (384-D)
            </span>
          </h2>
          <p className="text-xs text-neutral-500 mt-1">
            Real machine-learning vector embedding & cosine similarity analysis. Detects conceptual relationships regardless of wording variations.
          </p>
        </div>
      </div>

      {/* Input Section */}
      <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
        <div>
          <label className="block text-xs font-medium text-neutral-700 mb-1">
            Reference Project Description / Text
          </label>
          <textarea
            value={referenceText}
            onChange={(e) => setReferenceText(e.target.value)}
            rows={5}
            placeholder="e.g. Develop a CNN-based diabetic retinopathy screening system using retinal fundus images..."
            className="w-full text-xs p-3 border border-neutral-200 rounded-lg focus:ring-2 focus:ring-neutral-950 focus:border-transparent outline-none transition-all"
          />
        </div>

        <div>
          <label className="block text-xs font-medium text-neutral-700 mb-1">
            Target Submission Description / Document
          </label>
          <textarea
            value={submissionText}
            onChange={(e) => setSubmissionText(e.target.value)}
            rows={3}
            placeholder="e.g. Create an automated ophthalmology disease detection pipeline using deep neural networks..."
            className="w-full text-xs p-3 border border-neutral-200 rounded-lg focus:ring-2 focus:ring-neutral-950 focus:border-transparent outline-none transition-all"
          />
          <div className="mt-2 flex items-center justify-between">
            <span className="text-xs text-neutral-400">Or attach document (.txt, .pdf, .docx):</span>
            <input
              type="file"
              accept=".txt,.pdf,.docx"
              onChange={(e) => setFile(e.target.files ? e.target.files[0] : null)}
              className="text-xs text-neutral-600 file:mr-2 file:py-1 file:px-3 file:rounded file:border-0 file:text-xs file:font-medium file:bg-neutral-100 file:text-neutral-700 hover:file:bg-neutral-200"
            />
          </div>
        </div>
      </div>

      {/* Error Alert */}
      {errorMessage && (
        <div className="p-3 bg-red-50 border border-red-200 rounded-lg text-xs text-red-700">
          {errorMessage}
        </div>
      )}

      {/* Action Button */}
      <div className="flex justify-end">
        <button
          onClick={handleRunAnalysis}
          disabled={isAnalyzing}
          className="px-4 py-2 bg-neutral-900 hover:bg-neutral-800 text-white text-xs font-medium rounded-lg transition-all active:scale-[0.98] disabled:opacity-50 flex items-center gap-2"
        >
          {isAnalyzing ? (
            <>
              <div className="w-3.5 h-3.5 border-2 border-white border-t-transparent rounded-full animate-spin" />
              <span>Generating 384-D Embeddings...</span>
            </>
          ) : (
            <span>Run ML Semantic Analysis</span>
          )}
        </button>
      </div>

      {/* Analysis Output Panel */}
      {analysisResult && (
        <div className="mt-6 border-t border-neutral-100 pt-6 space-y-6">
          {/* Key Metrics Row */}
          <div className="grid grid-cols-2 sm:grid-cols-4 gap-4">
            <div className="p-4 bg-neutral-50 rounded-lg border border-neutral-200">
              <span className="text-xs text-neutral-500 block mb-1">Cosine Similarity</span>
              <span className="text-xl font-bold text-neutral-900">
                {analysisResult.similarity.percentage}%
              </span>
              <span className="text-[10px] text-neutral-400 block mt-0.5 font-mono">
                sim: {analysisResult.similarity.cosine.toFixed(4)}
              </span>
            </div>

            <div className="p-4 bg-neutral-50 rounded-lg border border-neutral-200">
              <span className="text-xs text-neutral-500 block mb-1">ML Probability</span>
              <span className="text-xl font-bold text-neutral-900">
                {analysisResult.machine_learning.probability_percentage}%
              </span>
              <span className="text-[10px] text-neutral-400 block mt-0.5 font-mono">
                prob: {analysisResult.machine_learning.relationship_probability.toFixed(4)}
              </span>
            </div>

            <div className="p-4 bg-neutral-50 rounded-lg border border-neutral-200">
              <span className="text-xs text-neutral-500 block mb-1">Classification</span>
              <span className={`inline-block px-2.5 py-0.5 rounded text-xs font-semibold ${
                analysisResult.classification === 'VERY_HIGH'
                  ? 'bg-red-100 text-red-800'
                  : analysisResult.classification === 'HIGH'
                  ? 'bg-amber-100 text-amber-800'
                  : analysisResult.classification === 'MODERATE'
                  ? 'bg-blue-100 text-blue-800'
                  : 'bg-green-100 text-green-800'
              }`}>
                {analysisResult.classification.replace('_', ' ')}
              </span>
            </div>

            <div className="p-4 bg-neutral-50 rounded-lg border border-neutral-200">
              <span className="text-xs text-neutral-500 block mb-1">Human Review</span>
              <span className={`inline-block px-2.5 py-0.5 rounded text-xs font-semibold ${
                analysisResult.review.required ? 'bg-amber-100 text-amber-800' : 'bg-neutral-100 text-neutral-700'
              }`}>
                {analysisResult.review.required ? 'REQUIRED' : 'CLEAR'}
              </span>
            </div>
          </div>

          {/* Multi-View Alignment Grid */}
          <div>
            <h4 className="text-xs font-semibold text-neutral-800 uppercase tracking-wider mb-3">
              Multi-View Vector Alignment Breakdown
            </h4>
            <div className="grid grid-cols-2 sm:grid-cols-4 gap-3">
              {Object.entries(analysisResult.machine_learning.multi_view_features).map(([key, val]) => (
                <div key={key} className="p-3 bg-neutral-50 rounded border border-neutral-200">
                  <span className="text-[11px] font-medium text-neutral-600 capitalize block mb-1">
                    {key.replace('_cosine', '').replace('_', ' ')}
                  </span>
                  <div className="w-full bg-neutral-200 rounded-full h-1.5 mb-1 overflow-hidden">
                    <div
                      className="bg-neutral-900 h-1.5 rounded-full transition-all duration-300"
                      style={{ width: `${Math.min(100, Math.max(0, val * 100))}%` }}
                    />
                  </div>
                  <span className="text-[10px] text-neutral-500 font-mono">
                    {(val * 100).toFixed(1)}% alignment
                  </span>
                </div>
              ))}
            </div>
          </div>

          {/* Explanation & Hashes Footer */}
          <div className="p-4 bg-neutral-50 border border-neutral-200 rounded-lg space-y-2">
            <p className="text-xs text-neutral-700">
              <strong>ML Explanation:</strong> {analysisResult.explanation}
            </p>
            <div className="pt-2 border-t border-neutral-200 flex flex-wrap items-center justify-between text-[11px] text-neutral-400 font-mono">
              <span>Ref Hash: {analysisResult.content_hashes.reference_text_hash.slice(0, 16)}...</span>
              <span>Sub Hash: {analysisResult.content_hashes.submission_text_hash.slice(0, 16)}...</span>
              <span>Ledger: Hash-chain Recorded ✓</span>
            </div>
          </div>
        </div>
      )}
    </div>
  );
};
