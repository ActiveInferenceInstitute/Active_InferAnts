---
name: Active Inference in C++
description: C++ implementation of Active Inference with belief updating, free energy minimization, and policy selection
---

# Active Inference in C++

## Overview

This skill provides a complete Active Inference implementation in C++,
demonstrating Bayesian belief updating, variational free energy calculation,
and expected free energy-based policy selection.

## Core Algorithms

1. **Belief Updating**: Bayesian inference using observation likelihoods to update posterior beliefs
2. **Free Energies**: Variational free energy for perception and expected free energy for planning, as defined in `../FREE_ENERGY.md`
3. **Action Selection**: The action with the lowest expected free energy
4. **Perception-Action Loop**: Iterative sense → infer → act cycle with generative model

## Key Files

- `src/ActiveInferenceAgent.cpp` — Source implementation
- `src/main.cpp` — Source implementation
- `run.sh` — Execution script (handles compilation if needed)
- `README.md` — Usage documentation and requirements

## Usage

```bash
cd 0_CONTEXT/Computer_Languages/Cpp/
./run.sh
```

## Language-Specific Features

- Compiled for high performance
- Direct memory management
- Low-level optimization opportunities

## Integration

- Tested via `master_controller.py test cpp`
- Benchmarked via `benchmark_suite.py`
- Listed in `languages.json` under category "Systems"

## Prerequisites

See `README.md` for C++-specific installation requirements.
