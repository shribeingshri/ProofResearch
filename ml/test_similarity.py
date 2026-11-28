import sys
import os
import argparse

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from ml.embedding_service import analyze_document_similarity
from ml.classifier_service import classifier_service

def main():
    parser = argparse.ArgumentParser(description="ProofResearch ML Similarity CLI")
    parser.add_argument("--text-a", type=str, required=True, help="First project text")
    parser.add_argument("--text-b", type=str, required=True, help="Second project text")
    args = parser.parse_args()

    analysis = analyze_document_similarity(args.text_a, args.text_b)
    feats = classifier_service.extract_pair_features(
        {"full_text": args.text_a, "title": args.text_a[:50]},
        {"full_text": args.text_b, "title": args.text_b[:50]}
    )
    feats["full_project_cosine"] = analysis["cosine_similarity"]
    ml_prob, category, review_req = classifier_service.predict_relationship(feats)

    print("\n==================================================")
    print("PROOFRESEARCH ML SEMANTIC SIMILARITY RESULT")
    print("==================================================")
    print(f"Model Name        : {analysis['model_name']}")
    print(f"Model Version     : {analysis['model_version']}")
    print(f"Embedding Dim     : {analysis['embedding_dimension']}")
    print(f"Cosine Similarity : {analysis['cosine_similarity']:.4f} ({analysis['cosine_percentage']}%)")
    print(f"ML Probability    : {ml_prob:.4f} ({float(round(ml_prob * 100.0, 2))}%)")
    print(f"Classification    : {category}")
    print(f"Human Review Req  : {review_req}")
    print(f"Ref Text Hash     : {analysis['text_a_hash']}")
    print(f"Sub Text Hash     : {analysis['text_b_hash']}")
    print("==================================================\n")

if __name__ == "__main__":
    main()
