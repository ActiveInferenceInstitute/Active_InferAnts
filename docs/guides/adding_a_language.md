# Adding a Language Implementation

How to add a new programming language to the Active InferAnts framework.

## Directory Structure

Create `0_CONTEXT/Computer_Languages/<LanguageName>/`:

```
<LanguageName>/
├── AGENTS.md           # Agent guidance (use template below)
├── README.md           # Language-specific documentation
├── SPEC.md             # Technical specification
├── active_inference.*  # Main implementation file
└── run.sh              # Build and run script
```

## Implementation Requirements

Every language implementation must include:

### 1. Generative Model (A/B/C/D Matrices)

Use the reference model of
[`FREE_ENERGY.md`](../../0_CONTEXT/Computer_Languages/FREE_ENERGY.md):

```
A matrix: 3×4 likelihood P(o|s); each state's column sums to 1
B matrix: 2 actions of 4×4 transitions P(s'|s,a)
C vector: 3 log preferences over observations
D vector: 4-element prior over the first state (uniform)
```

### 2. Core Functions

| Function | Description |
|----------|-------------|
| Initialize agent | Set up A, B, C, D matrices and belief state |
| Update beliefs | Bayesian posterior = likelihood × prior |
| Calculate variational free energy | Perception: the free energy of the beliefs, given the observation received |
| Calculate expected free energy | Planning: the free energy expected after each action |
| Select action | Choose action minimizing expected free energy |
| Step | Execute one inference-action cycle; the predicted beliefs become the next prior |

### 3. Run Script (`run.sh`)

```bash
#!/bin/bash
# Build and run the Active Inference implementation
<compile_command>
<run_command>
```

## AGENTS.md Template

```markdown
# AGENTS.md — <Language Name>

> Agent guidance for the `0_CONTEXT/Computer_Languages/<Language>` directory.

## Purpose

<Language> implementation of Active Inference for the Active InferAnts framework.

## Directory Contents

- 📄 `active_inference.*` — Main implementation
- 📄 `run.sh` — Build and execution script

## Agent Instructions

- Maintain generative model consistency (A/B/C/D matrices).
- Ensure run.sh works with standard toolchain.
- Follow the repository's CC BY 4.0 license.
```

## Testing

Print the same five `Cycle` lines as `free_energy_reference.py`, add the port to
`PORTS` in `tests/test_free_energy_reference.py`, and run:

```bash
uv run --no-sync pytest tests/test_free_energy_reference.py -k <LanguageName>
```

Then add the port to the language table with its status: ✅ only if that test passed.

Use the benchmark suite:

```bash
cd 0_CONTEXT/Computer_Languages
python3 benchmark_suite.py
```
