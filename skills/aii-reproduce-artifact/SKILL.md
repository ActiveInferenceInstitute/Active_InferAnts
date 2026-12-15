---
name: aii-reproduce-artifact
description: "Verify a public artifact against an archive or rerun a source-bound scientific build to reproduce a figure, manuscript, or numerical output."
---


# Reproduce a research artifact

Decide whether the request is to verify published bytes, reproduce the scientific results, or rebuild a publication. Write down what must agree before running anything, such as SHA-256, semantic cross-reference check, or numerical comparisons with stated tolerances.

## Establish source and output identity

1. Locate the reviewed release or DOI edition and its checksums. Verify the actual downloaded artifact against an independently obtained expected digest. Preserve the manifest and release locator.
2. Inspect source and dependency declarations. Use exact producer, model and template commits, the lockfile, interpreter version, runtime settings and compiler or renderer versions. Keep original archived inputs and local output roots separate. Review any external archives or install steps before executing the documented recipe.
3. Record source differences, including date/version configuration, model inputs, seeds, native witness files and tool versions. Missing inputs or toolchains each need an explicit status before continuing a smaller supported profile.

## Report the result

Record the source, command, profile, input digests, tool versions, exit outcome, artifact hashes, and comparisons. State independently whether you verified archived bytes, executed a numerical replay, or generated a manuscript. A matching archived PDF can establish distribution identity while numerical rerun remains unavailable. Cite the Edition DOI and exact records inspected.

Adapted from Daniel Ari Friedman's MIT-licensed Power suite skill. This adaptation selects the publication evidence sequence and incorporates it into the general artifact reproduction workflow. [Upstream Power skill](https://github.com/ActiveInferenceInstitute/active_inference_power/blob/291d701449020475e95c704a82a17a44b6e448ea/.agents/skills/active-inference-power/SKILL.md)

## Issue a verdict for each requested result

For an archived PDF, record the edition locator, expected and measured digests, and reported and measured page counts. When the bytes match, report distribution identity. A mismatch leaves the identity unresolved even if the title and page count agree. Use the original bytes for a repeat comparison.

For numerical replay, record the independently computed quantity and declared tolerance. For a build, record the renderer, receipt and generated artifact. Return separate verdicts for the checks the user requested. A passing distribution check remains useful if the fixture needed for replay is unavailable.

## First check

Check the archived PDF against its edition witness and return the expected and actual SHA-256 and page counts. For a second file with the same title and page count but a different digest, preserve it separately and report a byte mismatch. If the user also asks for a rerun and its inputs are unavailable, retain the archive finding and report the missing replay inputs separately.

## Choose a reference

- [Step-by-Step numerical or manuscript build](references/step-by-step.md). Choose the scientific-only or full manuscript profile and keep the parity evidence with its inputs.
- [Active Computeference manuscript integrity](references/computeference.md). Verify PDF bytes and page count across the declared distribution channels.
- [FEP Evolution native reproduction](references/fep-evolution.md). Resolve exact owners and pins for numerical, formal, and manuscript production.
- [Active Inference Power publication workflow](references/power.md). Check the qualified production profile and custody of its shared output root.

## Inputs

- Target artifact and edition
- Exact source revisions and documented build profile
- Checksums, inputs, and any archived witnesses

## Expected outputs

- Artifact comparison and source-bound run record
- Separate verdicts for integrity, numerical replay, and rendering checks

## Skill prerequisites

- aii-trace-research-claim

## Sources

- <https://github.com/ActiveInferenceInstitute/Step_By_Step_Active_Inference/blob/30c25a2a730e639c97858b286b447e9e711d46cd/README.md>
- <https://github.com/ActiveInferenceInstitute/Step_By_Step_Active_Inference/blob/30c25a2a730e639c97858b286b447e9e711d46cd/docs/reproducibility/numerical-parity.md>
- <https://github.com/ActiveInferenceInstitute/active-computeference/blob/9d9b017c8b035f0936f1922228960639e1ae249a/docs/release-verification-1.0.2.md>
- <https://github.com/ActiveInferenceInstitute/FEP_Evolution/blob/d17fa377da6127a43fcd21a81638bbfe37209493/docs/reproduction/current-reproduction.md>
