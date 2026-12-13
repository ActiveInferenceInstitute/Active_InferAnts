# Model contracts and operational phases in Active InferAnts

## Reading the cover

Before running Template stage 03, stage the page-two figure from the repository root. The cover itself resolves directly from the manuscript directory.

```sh
mkdir -p output/figures
cp docs/manuscript/figures/steps.png docs/manuscript/figures/figure_registry.json output/figures/
```

[Moving the sensor precision](front_steps.md) follows the title page. Rebuild its [source diagram](figures/steps.svg) with the same command using `steps` in place of `cover`.

An illustrative prior centered at zero and a measurement at four combine at three when sensory precision is three times the prior precision.

The [editable drawing](figures/cover.svg) supplies the [print image](figures/cover.png). To rebuild it from this directory, run `rsvg-convert -w 2240 -o figures/cover.png figures/cover.svg`.


This repository report documents the public implementation and its evidence.
Start with the [abstract](00_abstract.md) and [introduction](01_introduction.md).
The numbered Markdown sources assemble in order. [Configuration](config.yaml)
records metadata and enabled formats, and [the bibliography](references.bib)
records the source revisions. The [documentation hub](../README.md) links to
the operating guides.

## Render and validate

Run from a disposable checkout of this repository with Git, uv, a supported Python,
Pandoc, XeLaTeX, latexmk, and the [template TeX dependencies](https://github.com/docxology/template/blob/87704feae0a4490ef7dad9c931d268e8c30273c2/docs/guides/startup-and-setup.md).
The [pinned renderer](https://github.com/docxology/template/tree/87704feae0a4490ef7dad9c931d268e8c30273c2)
discovers this `docs/manuscript/` and writes reports under `output/`.

```bash
source_checkout="$(pwd -P)"
project="$(basename "$source_checkout")"
renderer_checkout="$(mktemp -d)/template"
git clone https://github.com/docxology/template.git "$renderer_checkout"
git -C "$renderer_checkout" checkout --detach 87704feae0a4490ef7dad9c931d268e8c30273c2
cd "$renderer_checkout"
uv sync --locked --no-default-groups
mkdir -p projects/working
ln -s "$source_checkout" "projects/working/$project"
uv run --no-sync python scripts/pipeline/stage_03_render.py --project "working/$project"
uv run --no-sync python scripts/pipeline/stage_04_validate.py --project "working/$project"
```

Review `output/pdf/<project>_combined.pdf`, the combined HTML under
`output/web/`, and the verdict and provenance under `output/reports/`.
The renderer's output is derived from these sources.
