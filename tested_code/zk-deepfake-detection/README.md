Circom Compiler Setup + One-Command Workflow (Windows)

This document explains only:
1) How to build and install the Circom compiler from source (Rust + Cargo)
2) How this repository is structured
3) How to run the full ZKP workflow using `regenerate_all.ps1`

This is intended as a quick-start technical reference.

---

## 1) Requirements (Windows)

You must have the following installed and available in PATH:

- Git
- Rust (via rustup)
- Node.js + npm
- SnarkJS (installed globally)

Verify installations:

```powershell
git --version
rustc --version
cargo --version
node -v
npm -v
snarkjs --version
````

---

## 2) Install Rust (Rustup)

Download and install Rust using the official installer:

```powershell
curl --proto "=https" --tlsv1.2 -sSf https://win.rustup.rs -o rustup-init.exe
.\rustup-init.exe
```

Select the default installation when prompted.

Close and reopen PowerShell to refresh PATH.

---

## 3) Build and Install Circom from GitHub (Source Build)

Clone the Circom repository:

```powershell
cd C:\Users\KIIT\OneDrive\Desktop\ZKP-circom
git clone https://github.com/iden3/circom.git
```

Build Circom in release mode:

```powershell
cd circom
cargo build --release
```

Install Circom globally:

```powershell
cargo install --path circom
```

Verify:

```powershell
circom --version
where circom
```

If `circom` is installed correctly, it will be available system-wide.

---

## 4) Install SnarkJS Globally

Install SnarkJS:

```powershell
npm i -g snarkjs
```

Verify:

```powershell
snarkjs --version
```

---

## 5) Repository Structure

This project root contains the following:

```
ZKP-circom/
├── circom/                 # Circom compiler source code (Rust)
├── circuits/               # ZKP circuit workspace (all circuit files and outputs)
├── README.md               # Full detailed documentation
├── README-SHORTCUT.md      # This file
├── regenerate_all.ps1      # One-command workflow script (PowerShell)
├── run_workflow.ps1        # Optional script (if present)
└── circuit_example.png     # Workflow diagram (optional reference image)
```

### circuits/ directory structure

The `circuits/` directory contains:

* `fib.circom` (the circuit source file — required)
* `input.json` (generated from user input)
* compilation outputs (`.r1cs`, `.wasm`, `.sym`)
* trusted setup outputs (`pot/*.ptau`)
* proof system outputs (`.zkey`, proof files)

Example layout:

```
circuits/
├── fib.circom
├── input.json
├── fib.r1cs
├── fib.sym
├── fib_js/
│   ├── fib.wasm
│   ├── generate_witness.js
│   └── witness_calculator.js
├── fib_input.wtns
├── pot/
│   ├── phase1_pot12_00.ptau
│   ├── phase1_pot12_01.ptau
│   └── phase1_pot12_final.ptau
├── fib_plonk_final.zkey
├── verification_key.json
├── proof.json
└── public.json
```

---

## 6) Using regenerate_all.ps1 (Full Workflow Automation)

The script `regenerate_all.ps1` regenerates the complete ZKP pipeline from scratch.

### What it does

When executed, the script performs the following operations inside `circuits/`:

1. Creates `input.json` using interactive user input (`fib1`, `fib2`)
2. Compiles `fib.circom` to generate:

   * `fib.r1cs`
   * `fib.sym`
   * `fib_js/fib.wasm`
   * `fib_js/generate_witness.js`
3. Runs Powers of Tau (Phase 1):

   * creates `pot/phase1_pot12_00.ptau`
   * contributes randomness to create `pot/phase1_pot12_01.ptau`
   * prepares Phase 2 to create `pot/phase1_pot12_final.ptau`
4. Runs PLONK setup (Phase 2):

   * creates `fib_plonk_final.zkey`
5. Generates witness:

   * creates `fib_input.wtns`
6. Exports verification key:

   * creates `verification_key.json`
7. Generates proof:

   * creates `proof.json` and `public.json`
8. Verifies proof:

   * prints whether verification succeeded

---

## 7) Running the Script

From the project root folder:

```powershell
cd C:\Users\KIIT\OneDrive\Desktop\ZKP-circom
.\regenerate_all.ps1
```

The script will prompt:

```text
Enter the value for fib1:
Enter the value for fib2:
```

Example run:

```text
PS C:\Users\KIIT\OneDrive\Desktop\ZKP-circom> ./regenerate_all.ps1
Enter the value for fib1: 13
Enter the value for fib2: 25
Changed directory to 'C:\Users\KIIT\OneDrive\Desktop\ZKP-circom\circuits'.
Starting full regeneration process...
Step 1: Creating input.json with fib1=13 and fib2=25...
Step 2: Compiling fib.circom...
Step 3: Regenerating Powers of Tau ceremony...
Step 4: Regenerating PLONK-specific setup...
Step 5: Generating the witness...
Step 6: Exporting the verification key...
Step 7: Generating the PLONK proof...
Step 8: Verifying the proof...
Verification successful. The proof is valid.
Full regeneration workflow complete.
```

---

## 8) Notes

* The script assumes `fib.circom` exists in `circuits/`.
* The script overwrites all generated output files during execution.
* Powers of Tau contribution requires manual entropy input when SnarkJS prompts for it.
* Proof generation uses PLONK.

---

## 9) Troubleshooting

### circom not found

Reopen PowerShell and check:

```powershell
where circom
circom --version
```

### snarkjs not found

Check global install:

```powershell
npm list -g --depth=0
snarkjs --version
```

### PowerShell script blocked

Enable script execution for the current session:

```powershell
Set-ExecutionPolicy -ExecutionPolicy Bypass -Scope Process
```

Then rerun:

```powershell
.\regenerate_all.ps1
```

```
::contentReference[oaicite:0]{index=0}
```
