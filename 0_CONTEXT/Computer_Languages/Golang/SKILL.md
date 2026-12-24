---
name: Active Inference in Golang
description: Golang implementation of Active Inference with belief updating, free energy minimization, and policy selection
---

# Active Inference in Golang

## Overview

This skill provides a complete Active Inference implementation in Golang,
demonstrating Bayesian belief updating, variational free energy calculation,
and expected free energy-based policy selection.

## Core Algorithms

1. **Belief Updating**: Bayesian inference using observation likelihoods to update posterior beliefs
2. **Free Energies**: Variational free energy for perception and expected free energy for planning, as defined in `../FREE_ENERGY.md`
3. **Action Selection**: The action with the lowest expected free energy
4. **Perception-Action Loop**: Iterative sense → infer → act cycle with generative model

## Key Files

- `GoLang_FreeEnergy.go` — The active inference agent
- `GoLang_Agent.go` — Ant states, without free energy
- `GoLang_Thing.go` — Source implementation
- `run.sh` — Execution script (handles compilation if needed)
- `README.md` — Usage documentation and requirements

## Usage

```bash
cd 0_CONTEXT/Computer_Languages/Golang/
./run.sh
```

## Language-Specific Features

- Compiled for high performance
- Direct memory management
- Low-level optimization opportunities

## Integration

- Tested via `master_controller.py test golang`
- Benchmarked via `benchmark_suite.py`
- Listed in `languages.json` under category "Systems"

## Prerequisites

See `README.md` for Golang-specific installation requirements.
