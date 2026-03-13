# Mathematical Foundations: Sentinel ZKP Forensic Lab

The **Sentinel ZKP** system relies on precise signal processing and Zero-Knowledge Proof (ZKP) mathematics to detect deepfakes. This document outlines the core formulas used in the system.

---

## 1. Feature Extraction (The Signal Processing Layer)

### Hanning Windowing
To eliminate edge-based high-frequency artifacts, we apply a **Hanning Window** $w(n)$ to the image crop $I(x, y)$ before processing:

$$w(x, y) = \frac{1}{2} \left[ 1 - \cos\left(\frac{2\pi x}{N-1}\right) \right] \cdot \frac{1}{2} \left[ 1 - \cos\left(\frac{2\pi y}{N-1}\right) \right]$$
$$I_{windowed}(x, y) = I(x, y) \cdot w(x, y)$$

### 2D Fast Fourier Transform (FFT)
The 2D Discrete Fourier Transform converts the image from spatial pixels to frequency components $F(u, v)$:

$$F(u, v) = \sum_{x=0}^{M-1} \sum_{y=0}^{N-1} I_{windowed}(x, y) e^{-j2\pi \left(\frac{ux}{M} + \frac{vy}{N}\right)}$$

### Log-Decibel PSD Normalization
The Power Spectral Density (PSD) is calculated and normalized in the decibel (dB) scale:
$$PSD(u, v) = |F(u, v)|^2$$
$$PSD_{dB}(u, v) = 10 \cdot \log_{10} \left( \frac{PSD(u, v)}{PSD(0, 0) + \epsilon} \right)$$

This makes the analysis invariant to global lighting shifts and image brightness.

---

## 2. Detection Logic (Biometric & Forensic Analysis)

### Identity Verification (L1 Distance)
To confirm two images $(P_{ref}, P_{sus})$ are the same subject, we compute the Manhattan distance:

$$D_{identity} = \sum_{i=0}^{N-1} |P_{ref, i} - P_{sus, i}|$$

**Condition**: $D_{identity} < 5.0$.

### Forensic Manipulation (Energy Deviation)
Deepfakes are detected by measuring the absolute difference in high-frequency energy between images. Let $W$ be a mask where $W_i = 1$ for $i \in [20, 39]$ and $0$ otherwise.

$$E_{HF}(P) = \sum_{i=0}^{N-1} P_i \cdot W_i$$
$$D_{forensic} = |E_{HF}(P_{ref}) - E_{HF}(P_{sus})|$$

**Deepfake Condition**: $D_{forensic} > 1.5$.

---

## 3. Cryptographic Layer (Scaling for ZKP)

Since ZKP circuits (Circom/SnarkJS) operate on prime fields (not decimals), all feature values are scaled by $S = 10^5$:

*   **L1 Distance**: Scaled linearly by $S$.
*   **Forensic Verification**: Computed at $S^2$ ($10^{10}$) precision to maintain precision during multiplication:

$$\left| \sum (P_{ref, i} \cdot S) \cdot (W_i \cdot S) - \sum (P_{sus, i} \cdot S) \cdot (W_i \cdot S) \right| > \text{DF}_{scaled}$$

The system uses **PLONK** to generate a proof that these equations hold true while keeping $P_{ref}$ and $P_{sus}$ private.
