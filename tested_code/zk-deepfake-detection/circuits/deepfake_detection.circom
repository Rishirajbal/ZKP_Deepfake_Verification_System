pragma circom 2.2.3;

// Helper template to convert number to bits and enforce constraints
template Num2Bits(n) {
    signal input in;
    signal output out[n];
    var lc1=0;

    var e2 = 1;
    for (var i = 0; i<n; i++) {
        out[i] <-- (in >> i) & 1;
        out[i] * (out[i] - 1) === 0;
        lc1 += out[i] * e2;
        e2 = e2 + e2;
    }

    lc1 === in;
}

// GreaterEqualThan component to compare two large numbers
template GreaterEqualThan(n) {
    signal input in[2];
    signal output out;

    component n2b = Num2Bits(n + 1);

    // To check in[0] >= in[1], we check if in[0] - in[1] + 2^n >= 2^n
    // This assumes |in[0] - in[1]| < 2^n
    n2b.in <== in[0] + (1 << n) - in[1];

    out <== n2b.out[n];
}

/*
 * DeepfakeDetection Circuit
 * Proves that a given private feature vector satisfies a classification condition.
 * Features: Azimuthally averaged power spectrum (300 points)
 * Condition: Sum(features[i] * weights[i]) + bias < threshold  => REAL
 */
template DeepfakeDetection(n) {
    // --- Inputs ---
    // features[n] is PRIVATE: The user's face features remain hidden.
    signal input features[n];
    
    // weights[n], bias, threshold are PUBLIC: The verified detection model parameters.
    signal input weights[n];
    signal input bias;
    signal input threshold;
    
    // --- Output ---
    // is_real is PUBLIC: Proves if the classification result is "Real" (1) or "Deepfake" (0).
    signal output is_real;

    // --- Constraints ---
    
    // 1. Calculate the Linear Classifier Score: Score = Sum(w_i * f_i) + bias
    signal scores[n + 1];
    scores[0] <== bias;

    for (var i = 0; i < n; i++) {
        scores[i + 1] <== scores[i] + features[i] * weights[i];
    }

    // 2. Perform the classification (Score < Threshold)
    // We use a large offset to handle negative field elements safely during comparison.
    // Score + offset >= Threshold + offset would be Deepfake.
    // threshold + offset >= Score + offset would be Real.
    
    var offset = 1000000000000000000; // 10^18 (well within 120-bit and 254-bit prime field)

    component get = GreaterEqualThan(120);
    get.in[0] <== threshold + offset;
    get.in[1] <== scores[n] + offset;

    // is_real = 1 if threshold >= scores[n], else 0
    is_real <== get.out;
}

// Instantiate the circuit with 300 features
component main {public [weights, bias, threshold]} = DeepfakeDetection(300);
