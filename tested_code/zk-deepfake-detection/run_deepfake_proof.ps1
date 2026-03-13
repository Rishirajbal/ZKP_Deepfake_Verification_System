# PowerShell Script to run the Deepfake Detection ZKP Workflow

$ErrorActionPreference = "Stop"
$circuitsDir = "circuits"

if (-not (Test-Path (Join-Path $circuitsDir "deepfake_detection.circom"))) {
    Write-Host "Error: Could not find 'deepfake_detection.circom' in the '$circuitsDir' directory."
    exit 1
}

Set-Location $circuitsDir
Write-Host "Starting Deepfake Detection ZKP process..."
Write-Host "----------------------------------------"

try {
    # Step 1: Compile the Circuit
    Write-Host "Step 1: Compiling deepfake_detection.circom..."
    circom deepfake_detection.circom --r1cs --wasm --sym
    Write-Host "✅ Done."

    # Step 2: PLONK Setup
    Write-Host "Step 2: PLONK-specific setup..."
    snarkjs plonk setup deepfake_detection.r1cs pot/phase1_pot12_final.ptau deepfake_plonk.zkey
    Write-Host "✅ Done."

    # Step 3: Generate the Witness
    Write-Host "Step 3: Generating the witness from input.json..."
    node deepfake_detection_js/generate_witness.js deepfake_detection_js/deepfake_detection.wasm input.json deepfake_witness.wtns
    Write-Host "✅ Done."

    # Step 4: Export Verification Key
    Write-Host "Step 4: Exporting the verification key..."
    snarkjs zkey export verificationkey deepfake_plonk.zkey verification_key.json
    Write-Host "✅ Done."

    # Step 5: Generate the ZK Proof
    Write-Host "Step 5: Generating the PLONK proof..."
    snarkjs plonk prove deepfake_plonk.zkey deepfake_witness.wtns proof.json public.json
    Write-Host "✅ Done."

    # Step 6: Verify the Proof
    Write-Host "Step 6: Verifying the proof..."
    $verificationResult = snarkjs plonk verify verification_key.json public.json proof.json
    
    if ($verificationResult -match "OK!") {
        Write-Host ""
        Write-Host "🎉 Verification successful! The proof is valid. 🎉" -ForegroundColor Green
        
        $publicOutputs = Get-Content -Raw public.json | ConvertFrom-Json
        $is_real = $publicOutputs[0]
        
        Write-Host "----------------------------------------"
        if ($is_real -eq "1") {
            Write-Host "Result: [REAL IMAGE]" -ForegroundColor Cyan
        } else {
            Write-Host "Result: [DEEPFAKE DETECTED]" -ForegroundColor Red
        }
        Write-Host "----------------------------------------"
    } else {
        Write-Host "❌ Verification failed!" -ForegroundColor Red
        Write-Host $verificationResult
    }

} catch {
    Write-Host "An error occurred: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
} finally {
    Set-Location ..
}
