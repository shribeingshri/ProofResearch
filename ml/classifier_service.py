import os
import pickle
import numpy as np
from typing import Dict, Any, Tuple, Optional
from sklearn.ensemble import RandomForestClassifier
from ml.embedding_service import get_text_embedding, calculate_cosine_similarity

MODEL_DIR = os.path.join(os.path.dirname(__file__), "models", "proofresearch-project-similarity")
RF_MODEL_PATH = os.path.join(MODEL_DIR, "rf_classifier.pkl")

class ProjectSimilarityClassifier:
    def __init__(self):
        self.rf_model: Optional[RandomForestClassifier] = None
        self._load_classifier()
        
    def _load_classifier(self):
        if os.path.exists(RF_MODEL_PATH):
            try:
                with open(RF_MODEL_PATH, "rb") as f:
                    self.rf_model = pickle.load(f)
                print(f"[ML Classifier] Loaded trained Random Forest classifier from {RF_MODEL_PATH}")
            except Exception as e:
                print(f"[ML Classifier] Could not load RF model: {e}")
                self.rf_model = None
        else:
            print("[ML Classifier] Pre-trained RF classifier not found. Using fallback feature weighting ensemble.")

    def extract_pair_features(self, project_a: Dict[str, Any], project_b: Dict[str, Any]) -> Dict[str, float]:
        """
        Extract multi-view semantic cosine features across canonical fields.
        """
        full_a = project_a.get("full_text", project_a.get("title", "") + " " + project_a.get("description", ""))
        full_b = project_b.get("full_text", project_b.get("title", "") + " " + project_b.get("description", ""))
        
        title_a = project_a.get("title", "")
        title_b = project_b.get("title", "")
        
        prob_a = project_a.get("problem_statement", "")
        prob_b = project_b.get("problem_statement", "")
        
        meth_a = project_a.get("methodology", "")
        meth_b = project_b.get("methodology", "")
        
        tech_a = project_a.get("technologies", "")
        tech_b = project_b.get("technologies", "")
        
        dom_a = project_a.get("domain", "")
        dom_b = project_b.get("domain", "")

        full_sim = calculate_cosine_similarity(get_text_embedding(full_a), get_text_embedding(full_b))
        title_sim = calculate_cosine_similarity(get_text_embedding(title_a), get_text_embedding(title_b)) if title_a and title_b else full_sim
        prob_sim = calculate_cosine_similarity(get_text_embedding(prob_a), get_text_embedding(prob_b)) if prob_a and prob_b else full_sim
        meth_sim = calculate_cosine_similarity(get_text_embedding(meth_a), get_text_embedding(meth_b)) if meth_a and meth_b else full_sim
        tech_sim = calculate_cosine_similarity(get_text_embedding(tech_a), get_text_embedding(tech_b)) if tech_a and tech_b else full_sim
        dom_sim = calculate_cosine_similarity(get_text_embedding(dom_a), get_text_embedding(dom_b)) if dom_a and dom_b else full_sim

        return {
            "full_project_cosine": float(round(full_sim, 4)),
            "title_cosine": float(round(title_sim, 4)),
            "problem_cosine": float(round(prob_sim, 4)),
            "methodology_cosine": float(round(meth_sim, 4)),
            "technology_cosine": float(round(tech_sim, 4)),
            "domain_cosine": float(round(dom_sim, 4))
        }

    def predict_relationship(self, features: Dict[str, float]) -> Tuple[float, str, bool]:
        """
        Predict relationship probability, category, and human review requirement.
        """
        full_cosine = features["full_project_cosine"]
        
        if self.rf_model is not None:
            feat_vector = np.array([[
                features["full_project_cosine"],
                features["title_cosine"],
                features["problem_cosine"],
                features["methodology_cosine"],
                features["technology_cosine"],
                features["domain_cosine"]
            ]], dtype=np.float32)
            probs = self.rf_model.predict_proba(feat_vector)[0]
            ml_prob = float(probs[1]) if len(probs) > 1 else float(probs[0])
        else:
            # Fallback multi-view weighted ensemble
            weights = {
                "full_project_cosine": 0.35,
                "problem_cosine": 0.25,
                "methodology_cosine": 0.20,
                "domain_cosine": 0.10,
                "technology_cosine": 0.10
            }
            weighted_score = sum(features[k] * w for k, w in weights.items() if k in features)
            ml_prob = float(np.clip(weighted_score, 0.0, 1.0))
            
        ml_percentage = float(round(ml_prob * 100.0, 2))
        
        # Categorize
        if ml_percentage >= 85.0:
            category = "VERY_HIGH"
            review_required = True
        elif ml_percentage >= 70.0:
            category = "HIGH"
            review_required = True
        elif ml_percentage >= 40.0:
            category = "MODERATE"
            review_required = True
        else:
            category = "LOW"
            review_required = False

        return float(round(ml_prob, 4)), category, review_required

classifier_service = ProjectSimilarityClassifier()
