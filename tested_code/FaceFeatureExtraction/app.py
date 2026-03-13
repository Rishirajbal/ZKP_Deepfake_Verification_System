import os
import subprocess
import json
import numpy as np
from flask import Flask, render_template, request, jsonify
from werkzeug.utils import secure_filename
import extract_features

app = Flask(__name__)
app.config['UPLOAD_FOLDER'] = 'uploads'
os.makedirs(app.config['UPLOAD_FOLDER'], exist_ok=True)

# Path configuration
ZKP_DIR = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', 'zk-deepfake-detection'))
CIRCUITS_DIR = os.path.join(ZKP_DIR, 'circuits')
PTAU_PATH = os.path.join(CIRCUITS_DIR, 'pot', 'phase1_pot12_final.ptau')

@app.route('/')
def index():
    return render_template('index.html')

@app.route('/verify_zkp', methods=['POST'])
def verify_zkp():
    if 'ref_image' not in request.files or 'sus_image' not in request.files:
        return jsonify({'error': 'Two images required'}), 400
    
    ref_file = request.files['ref_image']
    sus_file = request.files['sus_image']
    
    ref_path = os.path.join(app.config['UPLOAD_FOLDER'], secure_filename(ref_file.filename))
    sus_path = os.path.join(app.config['UPLOAD_FOLDER'], secure_filename(sus_file.filename))
    
    ref_file.save(ref_path)
    sus_file.save(sus_path)
    
    try:
        # 1. Feature Extraction (Matching the Circuit: 40 points)
        ref_features = extract_features.extract_face_features(ref_path, N=40)
        sus_features = extract_features.extract_face_features(sus_path, N=40)
        
        # 2. Model parameters (Must match the Circuit constraints)
        scale = 100_000
        n = 40
        weights = np.zeros(n)
        weights[20:] = 1.0 # Focus on high frequencies (bins 20-40)
        
        # Analysis for Identity (L1 Distance)
        l1_dist = np.sum(np.abs(ref_features - sus_features))
        id_threshold_val = 5.0 
        identity_match = 1 if l1_dist < id_threshold_val else 0

        # Analysis for Forensic (Deviation approach)
        ref_score = np.sum(ref_features[20:] * weights[20:])
        sus_score = np.sum(sus_features[20:] * weights[20:])
        
        # We detect deepfake if the high-frequency energy deviates significantly 
        # from the subject's baseline (the reference image).
        score_diff = abs(sus_score - ref_score)
        
        # Based on your TEST images: 
        #   - Same Image: Score Diff = 0.0
        #   - Real vs Fake: Score Diff = 2.4
        # A threshold of 1.5 is ideal.
        df_threshold_val = 1.5 
        
        is_deepfake = 1 if score_diff > df_threshold_val else 0
        
        # 3. Create ZKP Input (Crucial: df_threshold must be scaled by scale^2)
        zkp_input = {
            "features_ref": [str(int(f * scale)) for f in ref_features],
            "features_sus": [str(int(f * scale)) for f in sus_features],
            "weights": [str(int(w * scale)) for w in weights],
            "id_threshold": str(int(id_threshold_val * scale)),
            "df_threshold": str(int(df_threshold_val * scale * scale))
        }
        
        input_json_path = os.path.join(CIRCUITS_DIR, 'input.json')
        with open(input_json_path, 'w') as f:
            json.dump(zkp_input, f)

        # 4. Execute ZKP Workflow
        current_dir = os.getcwd()
        os.chdir(CIRCUITS_DIR)
        
        try:
            # Full Re-compile and Re-setup for the new circuit logic
            subprocess.run(['circom', 'dual_image_verify.circom', '--r1cs', '--wasm', '--sym'], check=True, shell=True)
            subprocess.run(['snarkjs', 'plonk', 'setup', 'dual_image_verify.r1cs', 'pot/phase1_pot12_final.ptau', 'dual_verify.zkey'], check=True, shell=True)
            subprocess.run(['snarkjs', 'zkey', 'export', 'verificationkey', 'dual_verify.zkey', 'verification_key.json'], check=True, shell=True)
            
            # Generate Witness and Prove
            subprocess.run(['node', 'dual_image_verify_js/generate_witness.js', 'dual_image_verify_js/dual_image_verify.wasm', 'input.json', 'witness.wtns'], check=True, shell=True)
            subprocess.run(['snarkjs', 'plonk', 'prove', 'dual_verify.zkey', 'witness.wtns', 'proof.json', 'public.json'], check=True, shell=True)
            result = subprocess.run(['snarkjs', 'plonk', 'verify', 'verification_key.json', 'public.json', 'proof.json'], capture_output=True, text=True, shell=True)
            
            with open('public.json', 'r') as f:
                public_outs = json.load(f)
                verified_status = int(public_outs[0])

            return jsonify({
                'success': True,
                'is_real': 0 if is_deepfake else 1,
                'identity_match': identity_match,
                'l1_dist': float(l1_dist),
                'id_threshold': float(id_threshold_val),
                'ref_score': float(ref_score),
                'sus_score': float(sus_score),
                'score_diff': float(score_diff),
                'df_threshold': float(df_threshold_val),
                'verification_output': result.stdout,
                'verified': verified_status
            })
        finally:
            os.chdir(current_dir)

    except Exception as e:
        return jsonify({'error': str(e)}), 500
    finally:
        if os.path.exists(ref_path): os.remove(ref_path)
        if os.path.exists(sus_path): os.remove(sus_path)

if __name__ == '__main__':
    app.run(debug=True, port=5000)
