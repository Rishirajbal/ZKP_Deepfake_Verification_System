import json
import numpy as np
import os

def generate_mock_features(is_deepfake=False, n=40):
    """
    Generate a mock 1D power spectrum (40 points).
    """
    x = np.linspace(0, 1, n)
    # Natural power-law decay
    base_decay = np.exp(-x * 5.0)
    
    if is_deepfake:
        # Add high-frequency "checkerboard" artifacts or smoothing
        # Case A: Excess noise (common in GANs)
        noise = 0.2 * np.random.uniform(0.5, 1.0, n)
        features = base_decay + noise
    else:
        # Clean decay for real images
        features = base_decay + 0.02 * np.random.normal(0, 0.1, n)
    
    # Normalize
    features /= (features[0] + 1e-8)
    return features

def generate_zkp_input(is_deepfake=False, n=40, scale=100_000):
    """
    Generate the input.json for the DualImageVerify Circom circuit.
    """
    ref_features = generate_mock_features(is_deepfake=False, n=n)
    
    if is_deepfake:
        # Suspect is a deepfake (significant deviation)
        sus_features = generate_mock_features(is_deepfake=True, n=n)
        # Shift identity slightly but keep it within match range (e.g., L1 < 5.0)
        sus_features[:10] = ref_features[:10] + 0.05 * np.random.normal(0, 1, 10)
    else:
        # Suspect is the same real image (zero or tiny deviation)
        sus_features = ref_features + 0.01 * np.random.normal(0, 1, n)
    
    # Weights for high frequencies (bins 20-40)
    weights = np.zeros(n)
    weights[20:] = 1.0
    
    id_threshold = 5.0 
    df_threshold = 1.5
    
    # Scale for Circom
    zkp_input = {
        "features_ref": [str(int(f * scale)) for f in ref_features],
        "features_sus": [str(int(f * scale)) for f in sus_features],
        "weights": [str(int(w * scale)) for w in weights],
        "id_threshold": str(int(id_threshold * scale)),
        "df_threshold": str(int(df_threshold * scale * scale))
    }
    
    return zkp_input

if __name__ == "__main__":
    # Case: Deepfake match
    print("Generating Deepfake input.json...")
    fake_input = generate_zkp_input(is_deepfake=True)
    with open("input.json", "w") as f:
        json.dump(fake_input, f, indent=2)
    print("Generated input.json (Deepfake Case)")
