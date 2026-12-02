# Tutorial: Grant Generation

Using the automated grant proposal pipeline.

## Overview

The grant generation pipeline at `1_PREPARE/Methods/Grant_Methods_1/` produces entity-specific grant proposals using catechism-based structured interviews.

## Pipeline Flow

```
1. Select Entity (researcher profile)
2. Select Funding Agency (DARPA, NSF, NIH, etc.)
3. Load Catechism (structured questions for agency)
4. Generate Proposal (entity answers × catechism structure)
5. Evaluate (scoring and feedback)
```

## Entities Available (17)

AIME, Active Inference Institute, Albarracin, Clippinger, Fields, Friston, Fuller, Gordon, Hipolito, Levin, Mobus, Ramstead, Synthetic Art/Entomology/Math/Philosophy, Systems 2024

## Funding Agencies (8)

DARPA, FLI, IARPA, NIH, NIST, NSF, SAM.gov, Templeton

## FieldSHIFT-2 research artifacts

FieldSHIFT-2 has a separate workflow for domain-shifted dissertations and
their evaluation against grant summaries. The
[research workflow guide](../guides/research_workflow.md#fieldshift-2-pipeline)
links to its scripts, archived artifacts, and execution requirements.
