# Preparation & Configuration

Data preparation, configuration management, research methods, agent implementations, and utility modules. This phase transforms raw research into actionable components.

## Contents

| Directory | Description |
|---|---|
| `General/` | Core Active Inference algorithms and general-purpose preparation |
| `Methods/` | Research methods, grant writing, theory translation |
| `Things/` | Agent implementations, digital twins, and PyMDP-based entities |
| `Utils/` | Security, compression, hashing, and general-purpose utilities |
| `configs/` | Configuration management for simulation parameters |

## Pipeline Position

```
0_CONTEXT → [1_PREPARE] → 2_OPERATE → ...
```

- **Input**: Research foundations from `0_CONTEXT`
- **Output**: Prepared agents, configurations, and data for `2_OPERATE`

## Key Components

- [FieldSHIFT-2 migration](Methods/Research/FieldSHIFT-2/README.md) routes to the standalone FieldShifter workflow and the public archive.
- **Research Fonds**: Archival fonds with 17 entity profiles and 8 funding agencies
- **Grant Methods**: Automated grant proposal generation pipeline

## Related

- Parent: [Active InferAnts](../README.md)
- Previous phase: [0_CONTEXT](../0_CONTEXT/README.md)
- Next phase: [2_OPERATE](../2_OPERATE/README.md)
