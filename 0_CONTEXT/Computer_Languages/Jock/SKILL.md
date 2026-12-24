---
name: Active Inference in Jock
description: Jock implementation of Active Inference with belief updating, free energy minimization, and policy selection
---

# Active Inference in Jock

## Overview

This skill provides a sketch of an Active Inference agent in Jock that no tool runs,
demonstrating Bayesian belief updating, variational free energy calculation,
and expected free energy-based policy selection.

## Core Algorithms

1. **Belief Updating**: Bayesian inference using observation likelihoods to update posterior beliefs
2. **Free Energies**: Variational free energy for perception and expected free energy for planning, as defined in `../FREE_ENERGY.md`
3. **Action Selection**: The action with the lowest expected free energy
4. **Perception-Action Loop**: Iterative sense → infer → act cycle with generative model

## Key Files

- `active_inference.jock` — Source implementation
- `run.sh` — Execution script (handles compilation if needed)
- `README.md` — Usage documentation and requirements

## Usage

```bash
cd 0_CONTEXT/Computer_Languages/Jock/
./run.sh
```

## Language-Specific Features

- Unconventional programming paradigm
- Demonstrates computational universality
- Educational value

## Integration

- Tested via `master_controller.py test jock`
- Benchmarked via `benchmark_suite.py`
- Listed in `languages.json` under category "Esoteric"

## Prerequisites

See `README.md` for Jock-specific installation requirements.
