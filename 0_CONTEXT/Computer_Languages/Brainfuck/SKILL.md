---
name: Active Inference in Brainfuck
description: Brainfuck sketch of a perception-action loop in byte arithmetic, without beliefs or free energies
---

# Active Inference in Brainfuck

## Overview

This skill provides a Brainfuck program, run by a Python interpreter,
illustrating a perception-action loop in byte arithmetic. It has no beliefs, and it does
not compute variational or expected free energy.

## Core Algorithms

1. **Prediction**: Byte arithmetic on a tape of cells; there are no probabilities
2. **Prediction Error**: A sum of bytes called free energy; this port does not compute the free energies of `../FREE_ENERGY.md`
3. **Action**: Built from the prediction error, the anticipation and the exploration factor
4. **Perception-Action Loop**: Iterative sense → infer → act cycle with generative model

## Key Files

- `Brainfuck_ActiveInference.py` — Source implementation
- `analysis.py` — Source implementation
- `category_theory.py` — Source implementation
- `config_schema.py` — Source implementation
- `visualization.py` — Source implementation
- `run.sh` — Execution script (handles compilation if needed)
- `README.md` — Usage documentation and requirements

## Usage

```bash
cd 0_CONTEXT/Computer_Languages/Brainfuck/
./run.sh
```

## Language-Specific Features

- Unconventional programming paradigm
- Demonstrates computational universality
- Educational value

## Integration

- Tested via `master_controller.py test brainfuck`
- Benchmarked via `benchmark_suite.py`
- Listed in `languages.json` under category "Esoteric"

## Prerequisites

See `README.md` for Brainfuck-specific installation requirements.
