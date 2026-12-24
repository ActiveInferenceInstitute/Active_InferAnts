---
name: Active Inference in Kotlin
description: Kotlin implementation of Active Inference with belief updating, free energy minimization, and policy selection
---

# Active Inference in Kotlin

## Overview

This skill provides a complete Active Inference implementation in Kotlin,
demonstrating Bayesian belief updating, variational free energy calculation,
and expected free energy-based policy selection.

## Core Algorithms

1. **Belief Updating**: Bayesian inference using observation likelihoods to update posterior beliefs
2. **Free Energies**: Variational free energy for perception and expected free energy for planning, as defined in `../FREE_ENERGY.md`
3. **Action Selection**: The action with the lowest expected free energy
4. **Perception-Action Loop**: Iterative sense → infer → act cycle with generative model

## Key Files

- `src/main/kotlin/com/activeinference/ActiveInference.kt` — Source implementation
- `run.sh` — Execution script (handles compilation if needed)
- `README.md` — Usage documentation and requirements

## Usage

```bash
cd 0_CONTEXT/Computer_Languages/Kotlin/
./run.sh
```

## Language-Specific Features

- Cross-platform runtime environment
- Extensive ecosystem and libraries
- Garbage collected memory management

## Integration

- Tested via `master_controller.py test kotlin`
- Benchmarked via `benchmark_suite.py`
- Listed in `languages.json` under category "JVM/.NET"

## Prerequisites

See `README.md` for Kotlin-specific installation requirements.
