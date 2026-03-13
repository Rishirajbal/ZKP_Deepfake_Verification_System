# Zero-Knowledge Proofs (ZKP): The Sentinel Circuit

This report details the cryptographic architecture of the **Sentinel ZKP** circuit, designed to verify forensic and identity match conditions without revealing private data.

## 1. Core Cryptographic Objective
The goal is to provide a non-interactive proof that two private images ($I_{ref}$ and $I_{sus}$) satisfy specific forensic and biometric constraints, while the underlying feature vectors remain **strictly confidential**.

## 2. Circuit Logic: `DualImageVerify.circom`
The circuit performs two primary parallel checks:

### A. Biometric Identity (L1 Distance)
The circuit computes the Manhattan distance across the entire feature spectrum ($N=40$):
$$\sum_{i=0}^{39} |Features_{Ref}[i] - Features_{Sus}[i]| < Threshold_{ID}$$
This verifies that both images belong to the same individual.

### B. Forensic Deviation (Deviation Match)
Instead of looking at a fixed score, the circuit computes the absolute difference in high-frequency energy between the suspect and the reference subject's known-real baseline:
*   $Energy_{Ref} = \sum_{i=20}^{39} Features_{Ref}[i]$
*   $Energy_{Sus} = \sum_{i=20}^{39} Features_{Sus}[i]$
*   $|Energy_{Ref} - Energy_{Sus}| > Threshold_{DF}$
*   **Proof Logic**: The proof is only valid if $Energy_{Sus}$ deviates significantly from $Energy_{Ref}$, indicating an artificial forensic signature.

## 3. Implementation (PLONK)
We use the **PLONK** proving system for its efficiency in generating proofs. The circuit consists of approximately **3,100 constraints**, and the proof generation is performed in less than 2 seconds on a standard browser/desktop environment.

## 4. Security of Data (Scaling)
Because Circom operates on large prime fields, we scale all normalized (0-1) features by a factor of $10^5$.
*   **Features/Weights**: $Scale = 100,000$
*   **Forensic Verification**: Computed at $Scale^2$ precision ($10^{10}$) to ensure that fine spectral deviations are cryptographically verifiable.
