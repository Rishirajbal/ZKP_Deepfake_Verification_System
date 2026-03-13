pragma circom 2.2.3;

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

template LessThan(n) {
    signal input in[2];
    signal output out;
    component n2b = Num2Bits(n + 1);
    n2b.in <== in[0] + (1 << n) - in[1];
    out <== 1 - n2b.out[n];
}

template AbsDiff(n) {
    signal input a;
    signal input b;
    signal output out;
    signal is_less;
    component lt = LessThan(n);
    lt.in[0] <== a;
    lt.in[1] <== b;
    is_less <== lt.out;
    
    signal diff_b_a;
    diff_b_a <== b - a;
    signal diff_a_b;
    diff_a_b <== a - b;

    signal term1;
    term1 <== is_less * diff_b_a;
    signal term2;
    term2 <== (1 - is_less) * diff_a_b;
    
    out <== term1 + term2;
}

template DualImageVerify(n) {
    signal input features_ref[n];
    signal input features_sus[n];
    signal input weights[n];
    signal input id_threshold;
    signal input df_threshold;
    signal output verified;

    // 1. Identity Verification (L1 Distance)
    component diffs[n];
    signal total_diff[n+1];
    total_diff[0] <== 0;
    for (var i = 0; i < n; i++) {
        diffs[i] = AbsDiff(32);
        diffs[i].a <== features_ref[i];
        diffs[i].b <== features_sus[i];
        total_diff[i+1] <== total_diff[i] + diffs[i].out;
    }

    component lt_id = LessThan(32);
    lt_id.in[0] <== total_diff[n];
    lt_id.in[1] <== id_threshold;
    signal same_identity <== lt_id.out;

    // 2. Forensic Deviation Verification
    // Calculate total energy in weights for both images
    signal ref_scores[n + 1];
    signal sus_scores[n + 1];
    ref_scores[0] <== 0;
    sus_scores[0] <== 0;
    for (var i = 0; i < n; i++) {
        ref_scores[i + 1] <== ref_scores[i] + features_ref[i] * weights[i];
        sus_scores[i + 1] <== sus_scores[i] + features_sus[i] * weights[i];
    }

    // Deepfake is detected if the energy level deviates significantly
    // scale^2 = 10^10, fits in 40 bits.
    component score_diff = AbsDiff(48);
    score_diff.a <== ref_scores[n];
    score_diff.b <== sus_scores[n];

    component gt_df = LessThan(48); 
    gt_df.in[0] <== df_threshold;
    gt_df.in[1] <== score_diff.out;
    signal is_deepfake <== gt_df.out;

    // Result is 1 if it is a "Verified Deepfake" (Same person, but tampered)
    verified <== same_identity * is_deepfake;
}

component main {public [weights, id_threshold, df_threshold]} = DualImageVerify(40);
