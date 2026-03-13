# ZKP Fibonacci with Circom + SnarkJS (PLONK) — Windows Setup + Full Workflow 

This repository is a complete, beginner-friendly **end-to-end demo** of building and verifying a **Zero-Knowledge Proof** using:

- **Circom** (ZK circuit language + compiler)
- **SnarkJS** (trusted setup + proof generation + verification)
- **PLONK** proving system
- **Powers of Tau** ceremony (Phase 1)

The included example circuit proves a **Fibonacci-like computation**:
- User provides `fib1` and `fib2`
- The circuit enforces `next = prev1 + prev2` up to `Fib(1000)`
- A proof is generated that the output is correct **without revealing all intermediate steps**

---

##  What This Project Demonstrates

You will learn how to:

1. Install Rust (required to build the Circom compiler)
2. Build & install Circom from the official GitHub repo
3. Write a circuit in Circom (`fib.circom`)
4. Compile the circuit → generate `.r1cs`, `.wasm`, `.sym`
5. Generate witness (`.wtns`) using the `.wasm`
6. Run Powers of Tau (Phase 1 setup)
7. Run PLONK setup (Phase 2)
8. Generate proof + verify proof using SnarkJS

---

##  Quick Concept Glossary (Simple Explanation)

### Circuit (`fib.circom`)
Your ZK "program".

### Constraints (`fib.r1cs`)
The actual math rules extracted from your circuit.
This is what the proof system proves you satisfied.

### Witness (`fib_input.wtns`)
All the internal signal values that satisfy the circuit constraints
(think: the full hidden working/calculation steps).

### Powers of Tau (`*.ptau`)
Universal cryptographic parameters required before generating proofs.
Phase 1 is reusable across many circuits (as long as the circuit fits its size).

### PLONK Setup Output (`*.zkey`)
Circuit-specific proving parameters for PLONK.

### Proof (`proof.json`)
The cryptographic proof that you followed the circuit constraints correctly.

### Public output (`public.json`)
The public outputs of your circuit execution (ex: `fibn`).

---

##  Recommended Repository Structure (What This Repo Contains)

```

circuits/
├── fib.circom
├── input.json
├── README.md
├── pot/
│   ├── phase1_pot12_00.ptau
│   ├── phase1_pot12_01.ptau
│   └── phase1_pot12_final.ptau
├── fib.r1cs
├── fib.sym
├── fib_js/
│   ├── fib.wasm
│   ├── generate_witness.js
│   └── witness_calculator.js
├── fib_input.wtns
├── fib_plonk_final.zkey
├── verification_key.json
├── proof.json
└── public.json

````

NOTE: Some of these files are **generated artifacts** (big/temporary) and usually should NOT be committed to GitHub.
A clean `.gitignore` is provided later.

---

#  Part A — Install Requirements

## 1) Install Git
Check:
```cmd
git --version
````

## 2) Install Node.js + npm

Check:

```cmd
node -v
npm -v
```

## 3) Install SnarkJS globally

```cmd
npm i -g snarkjs
```

Verify:

```cmd
snarkjs --version
```

---

#  Part B — Install Circom Compiler (From Official GitHub Repo)

Circom is a DSL for writing arithmetic circuits. The Circom compiler is written in Rust. ([GitHub][3])
To build it from source, the official docs recommend using Rust + Cargo. ([Circom Documentation][1])

---

## 1) Install Rust (Windows CMD)

### Download and run Rustup installer:

```cmd
curl --proto "=https" --tlsv1.2 -sSf https://win.rustup.rs -o rustup-init.exe
rustup-init.exe
```

Select:

```
1) Proceed with standard installation
```

 IMPORTANT: Close CMD and open again (PATH refresh)

Verify:

```cmd
rustc --version
cargo --version
```

---

## 2) Clone Circom

```cmd
cd C:\Users\KIIT\OneDrive\Desktop\ZKP-circom
git clone https://github.com/iden3/circom.git
cd circom
```

---

## 3) Build Circom (Release Mode)

```cmd
cargo build --release
```

This generates:

```
target\release\circom.exe
```

---

## 4) Install Circom Globally

```cmd
cargo install --path circom
```

This installs:

```
C:\Users\<YOU>\.cargo\bin\circom.exe
```

Verify:

```cmd
circom --version
where circom
```

---

#  Part C — Write and Compile the Fibonacci Circuit

## 1) Create a workspace for circuits

Go back:

```cmd
cd ..
mkdir circuits
cd circuits
```

---

## 2) Create the circuit file: `fib.circom`

###  fib.circom

```circom
pragma circom 2.2.3;

template Fib(n) {
    signal input fib1;
    signal input fib2;
    signal output fibn;

    signal a[n + 2];

    // Initial values
    a[0] <== fib1;
    a[1] <== fib2;

    // Enforce recurrence:
    // a[i+2] = a[i] + a[i+1]
    for (var i = 0; i < n; i++) {
        a[i + 2] <== a[i] + a[i + 1];
    }

    // Output after n steps
    fibn <== a[n];
}

component main = Fib(1000);
```

 This is a Fibonacci-like sequence:

* It starts from `fib1`, `fib2` (user-controlled)
* It repeats addition 1000 times
* Output is `fibn`

---

## 3) Compile the circuit

```cmd
circom fib.circom --r1cs --wasm --sym
```

### What this generates

* `fib.r1cs` → constraint system
* `fib.sym` → debugging symbols
* `fib_js/fib.wasm` → witness generator binary
* `fib_js/generate_witness.js` → script that uses wasm

---

#  Part D — Provide Inputs + Generate Witness

## 1) Create `input.json`

Example:

```json
{
  "fib1": "1",
  "fib2": "17"
}
```

---

## 2) Generate witness (`.wtns`)

```cmd
node fib_js\generate_witness.js fib_js\fib.wasm input.json fib_input.wtns
```

 `fib_input.wtns` contains the full internal Fibonacci chain values
needed for proof generation.

---

## 3) (Optional) Validate witness satisfies constraints

```cmd
snarkjs wtns check fib.r1cs fib_input.wtns
```

If no errors appear, witness is valid 

---

#  Part E — Powers of Tau Setup (Phase 1)

SnarkJS supports Groth16, PLONK, and ceremonies like Powers of Tau. ([GitHub][2])
Circom’s proving guide uses Powers of Tau before creating proofs. ([Circom Documentation][4])

---

## 1) Create a folder for ptau files

```cmd
mkdir pot
```

---

## 2) Start a new Powers of Tau ceremony (bn128, power=12)

```cmd
snarkjs powersoftau new bn128 12 pot\phase1_pot12_00.ptau -v
```

### Meaning

* `bn128` = curve used (common for Ethereum pairing-friendly proofs)
* `12` = supports up to approx `2^12 = 4096` constraints

---

## 3) Contribute randomness

```cmd
snarkjs powersoftau contribute pot\phase1_pot12_00.ptau pot\phase1_pot12_01.ptau --name="First Contribution" -v
```

When prompted for random text, type anything (this is your entropy).

---

## 4) Prepare Phase 2

```cmd
snarkjs powersoftau prepare phase2 pot\phase1_pot12_01.ptau pot\phase1_pot12_final.ptau -v
```

 This final `.ptau` is used for circuit-specific setup (PLONK setup).

---

#  Part F — PLONK Setup (Phase 2) + Proof + Verification

## 1) PLONK setup

```cmd
snarkjs plonk setup fib.r1cs pot\phase1_pot12_final.ptau fib_plonk_final.zkey
```

This produces:

* `fib_plonk_final.zkey` → proving data for the circuit

---

## 2) Export verification key

```cmd
snarkjs zkey export verificationkey fib_plonk_final.zkey verification_key.json
```

This produces:

* `verification_key.json` → verifier uses this

---

## 3) Generate proof

```cmd
snarkjs plonk prove fib_plonk_final.zkey fib_input.wtns proof.json public.json
```

This produces:

* `proof.json` → the actual ZK proof
* `public.json` → public output signals (like `fibn`)
