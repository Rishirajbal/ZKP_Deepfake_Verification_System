# PowerShell Script to Regenerate the Entire ZKP Workflow from Scratch

# This script assumes ONLY 'fib.circom' exists in the 'circuits' directory.
# It will generate EVERYTHING else needed for the proof, including the 'fib_js'
# helper scripts, the trusted setup files, keys, and the final proof.
# ALL existing generated files will be overwritten.

# --- User Input ---
param (
    [string]$fib1 = (Read-Host "Enter the value for fib1"),
    [string]$fib2 = (Read-Host "Enter the value for fib2")
)

# --- Configuration ---
$ErrorActionPreference = "Stop" # Exit script on any error
$circuitsDir = "circuits"      # The directory where all circuit operations happen

# --- Pre-flight Check ---
if (-not (Test-Path (Join-Path $circuitsDir "fib.circom"))) {
    Write-Host "Error: Could not find 'fib.circom' in the '$circuitsDir' directory."
    Write-Host "Please ensure 'fib.circom' exists and run this script from the project root."
    exit 1
}

# Navigate into the circuits directory for all subsequent commands.
Set-Location $circuitsDir
Write-Host "Changed directory to '$((Get-Location).Path)'."
Write-Host "Starting full regeneration process..."
Write-Host "----------------------------------------"

try {
    # --- Step 1: Create input.json ---
    Write-Host "Step 1: Creating input.json with fib1=$fib1 and fib2=$fib2..."
    $jsonContent = @"
{
  "fib1": "$fib1",
  "fib2": "$fib2"
}
"@
    Set-Content -Path "input.json" -Value $jsonContent
    Write-Host "✅ Done."
    Write-Host ""


    # --- Step 2: Compile the Circom Circuit ---
    Write-Host "Step 2: Compiling fib.circom to generate .r1cs, .sym, and the 'fib_js' directory..."
    # The --wasm flag directs the compiler to create the fib_js directory
    # and generate fib.wasm and generate_witness.js inside it.
    circom fib.circom --r1cs --wasm --sym
    Write-Host "✅ Done."
    Write-Host ""


    # --- Step 3: Powers of Tau (Phase 1) ---
    Write-Host "Step 3: Regenerating Powers of Tau ceremony..."
    # Ensure the 'pot' directory exists
    New-Item -ItemType Directory -Path "pot" -Force | Out-Null
    Write-Host "  -> Creating new ceremony..."
    snarkjs powersoftau new bn128 12 pot/phase1_pot12_00.ptau -v
    Write-Host "  -> Contributing randomness..."
    snarkjs powersoftau contribute pot/phase1_pot12_00.ptau pot/phase1_pot12_01.ptau --name="First Contribution" -v
    Write-Host "  -> Preparing for Phase 2..."
    snarkjs powersoftau prepare phase2 pot/phase1_pot12_01.ptau pot/phase1_pot12_final.ptau -v
    Write-Host "✅ Done."
    Write-Host ""


    # --- Step 4: PLONK Setup (Phase 2) ---
    Write-Host "Step 4: Regenerating PLONK-specific setup..."
    snarkjs plonk setup fib.r1cs pot/phase1_pot12_final.ptau fib_plonk_final.zkey
    Write-Host "✅ Done."
    Write-Host ""


    # --- Step 5: Generate the Witness ---
    Write-Host "Step 5: Generating the witness from input.json..."
    node fib_js/generate_witness.js fib_js/fib.wasm input.json fib_input.wtns
    Write-Host "✅ Done."
    Write-Host ""


    # --- Step 6: Export Verification Key ---
    Write-Host "Step 6: Exporting the verification key..."
    snarkjs zkey export verificationkey fib_plonk_final.zkey verification_key.json
    Write-Host "✅ Done."
    Write-Host ""


    # --- Step 7: Generate the ZK Proof ---
    Write-Host "Step 7: Generating the PLONK proof..."
    snarkjs plonk prove fib_plonk_final.zkey fib_input.wtns proof.json public.json
    Write-Host "✅ Done."
    Write-Host ""


    # --- Step 8: Verify the Proof ---
    Write-Host "Step 8: Verifying the proof..."
    $verificationResult = snarkjs plonk verify verification_key.json public.json proof.json
    
    # Check the output of the verification command.
    if ($verificationResult -match "OK!") {
        Write-Host ""
        Write-Host "🎉 Verification successful! The proof is valid. 🎉" -ForegroundColor Green
    } else {
        Write-Host ""
        Write-Host "❌ Verification failed! The proof is invalid. ❌" -ForegroundColor Red
        Write-Host $verificationResult
    }

} catch {
    Write-Host ""
    Write-Host "An error occurred:" -ForegroundColor Red
    Write-Host $_.Exception.Message -ForegroundColor Red
    exit 1
} finally {
    # Go back to the root directory when done or on error.
    Set-Location ..
}

Write-Host ""
Write-Host "Full regeneration workflow complete."
