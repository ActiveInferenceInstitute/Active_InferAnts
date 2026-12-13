# Step-by-Step numerical or manuscript build

Prepare its locked checkout. Use a fresh output path for each build. Run the scientific-only profile for model and numerical outputs.

```sh
uv run --locked step-by-step build --scientific-only --output output/science
```

For a full manuscript, prepare the pinned `docxology/template` checkout and supported Pandoc, Crossref, XeLaTeX and fonts. Follow the upstream README's render and local CI commands. Check `artifacts.json` for source/runtime/file digests and `render.json` for each format and cross-reference check. For the SPM/Octave comparisons, use the version-matched `spm-witnesses/` archive and the two source comparators. Report the selected Figure 17 averaging mode, seeded run and tolerances. [Build and local CI guide](https://github.com/ActiveInferenceInstitute/Step_By_Step_Active_Inference/blob/30c25a2a730e639c97858b286b447e9e711d46cd/README.md) · [SPM numerical parity](https://github.com/ActiveInferenceInstitute/Step_By_Step_Active_Inference/blob/30c25a2a730e639c97858b286b447e9e711d46cd/docs/reproducibility/numerical-parity.md)
