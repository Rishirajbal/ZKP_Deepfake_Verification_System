# Deepfake Forensics: Frequency-Domain Analysis

This project uses advanced frequency-domain forensic attributes to distinguish authentic face images from deepfakes. This report explains the underlying signal processing principles and the "Sentinel" detection model.

## 1. Fast Fourier Transform (FFT) with Hanning Windowing
To analyze an image's frequency components, we apply a **2D Fast Fourier Transform (FFT)**. However, to ensure the accuracy of the spectral data, we first apply a **Hanning Window** to the cropped face:
*   **Windowing**: Gradually tapers the edges of the image to black. This prevents "spectral leakage"—artificial high-frequency noise caused by the sharp edges of a square crop.
*   **Result**: The Fourier spectrum represents only the internal textures of the face, not the boundary of the image.

## 2. Power Spectral Density (PSD) & Decibel Scaling
The system calculates the energy distribution across different frequencies. For forensic consistency, we use **Decibel (dB) Scaling**:
*   **Formula**: $10 \cdot \log_{10}(P / P_{DC})$
*   **Normalization**: By dividing the power ($P$) by the DC component ($P_{DC}$), we make the analysis invariant to lighting conditions and camera exposure.

## 3. Azimuthal Averaging
The 2D power spectrum is compressed into a **1D Radial Feature Vector** using azimuthal averaging. This averages all frequency components at a specific radius from the center, creating a "signature" of the image's texture complexity.

## 4. The Deviation-Based Detection Model
Unlike older systems that look for a fixed amount of noise, Sentinel ZKP uses **Deviation Analysis**:
*   **The Baseline**: Every real face has a unique high-frequency "fingerprint."
*   **The Suspect**: We compare the suspect's high-frequency energy against the reference subject's baseline.
*   **The Detection**: Deepfakes typically deviate from this baseline in two ways:
    *   **Excess Energy**: Caused by GAN upsampling artifacts (checkerboard noise).
    *   **Deficient Energy**: Caused by over-smoothing or blurring applied to hide GAN artifacts.
*   **Decision**: If the absolute difference (deviation) exceeds the **Forensic Threshold (1.5)**, the image is flagged.

## 5. Summary of the Feature Vector
The system extracts a 40-point feature vector:
*   **Bins 0-20**: Structural frequencies used for **Identity Verification**.
*   **Bins 20-40**: High-frequency "Forensic Bins" used for **Deviation Analysis**.
