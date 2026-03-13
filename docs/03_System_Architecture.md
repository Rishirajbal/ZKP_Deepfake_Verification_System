# System Architecture: Sentinel ZKP Forensic Lab

The **Sentinel ZKP** system is a three-layer privacy-preserving forensic architecture designed to detect deepfakes while protecting the original imagery and identity data.

## 1. Architectural Layers

### Layer 1: Forensic UI (The Frontend)
*   **Branding**: **Sentinel ZKP Forensic Lab.**
*   **Technology**: Flask (Python) with an asynchronous JavaScript interface.
*   **Key Features**:
    *   **Live Forensic Terminal**: Real-time logging of ZKP generation and verification steps.
    *   **Dashboard**: Displays critical metrics like L1 Identity Distance, Forensic Deviation, and Proof Status.
    *   **Privacy-First UX**: All images and extracted features are deleted immediately after the proof is generated.

### Layer 2: Signal Processing Backend (The Core)
*   **Module**: `extract_features.py`.
*   **Functionality**:
    1.  **Hanning Windowing**: Smoothes image edges before analysis.
    2.  **2D-FFT Engine**: Decomposes face textures into frequency components.
    3.  **Log-Decibel PSD**: Standardizes frequency energy for biometric and forensic comparison.
    4.  **Azimuthal Average**: Compresses the 2D data into a 40-point 1D radial signature.

### Layer 3: Cryptographic Proving Layer (The ZKP Engine)
*   **Technology**: **Circom 2.1** and **SnarkJS**.
*   **Logic**: Executes `DualImageVerify.circom` to prove forensic manipulation.
*   **Proving System**: **PLONK** with a universal trusted setup.
*   **Outputs**: Generates `proof.json` and `public.json` to be verified by any third party.

## 2. Integrated Workflow (Sentinel Protocol)
1.  **Baseline Extraction**: The reference (authentic) image is processed into a 1D frequency profile.
2.  **Target Analysis**: The suspect image is processed into its own 1D profile.
3.  **Verification Check**: The backend calculates:
    *   **Identity (L1 Dist)**: Must be $< 5.0$.
    *   **Manipulation (Deviation)**: Must be $> 1.5$.
4.  **ZKP Generation**: If conditions are met, the ZKP engine generates a cryptographic proof that confirms these facts without revealing the actual feature values.
5.  **Final Result**: The dashboard indicates **"DEEPFAKE DETECTED"** or **"AUTHENTIC MATCH."**
