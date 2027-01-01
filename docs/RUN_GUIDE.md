# Run guide — the gate

`./run.sh` is the single entry point. CI invokes the same arms; commands are
not duplicated in workflow YAML. With no arguments it runs `test-fast`.
`./run.sh --help` lists the arms; `./run.sh gate` runs the complete local gate.

GitHub Actions is billing-locked for this organisation. Local runs are the
only gate; a green local run is not proof that a hosted job has run. Every job
in `.github/workflows/ci.yml` is advisory (non-required), and the workflow stays
`disabled_manually` on GitHub until an owner enables it. When enabled, pull
requests opt in with the `ci:hosted` label: one `test` leg (Python 3.12) plus
path-scoped `gnn conformance (pinned)` when GNN specs, upstream pins or their
consumers change. Push to `main`, `workflow_dispatch` and the weekly Monday
05:41 UTC schedule run the full 3.12-3.14 matrix and the pinned GNN conformance.

## Environment

`./run.sh setup` checks for uv 0.13.6, the release used in CI. Help and
other arms use the current environment without checking the uv version.
Dependencies are declared in `pyproject.toml`; the universal `uv.lock` is shared
by local setup and every CI interpreter. Refresh it with `uv lock` after an
intentional dependency change.

Before running `gnn`, `test-full`, `gate`, or `metrics`, install
[Node.js](https://nodejs.org/en/download) 22, 24, or 26 and make sure `node`
is on `PATH`. The Gaussian checkpoint test uses it as an independent oracle.
`setup`, `lint`, `test-fast`, and `docs` do not require Node.js.

```bash
./run.sh setup                   # uv sync --locked --extra dev --extra docs
./run.sh                         # fast tests; no setup or downloads
./run.sh lint docs               # selected arms
./run.sh gate                    # complete local gate, no overlapping tests
```

Setup selects `$UV_PYTHON`, else the gate interpreter (`$PYTHON`, then the
existing `.venv/bin/python`, then `python3`). For a new environment matching the
primary CI job, use `UV_PYTHON=3.12 ./run.sh setup`. Other arms never sync the
environment; they use `$PYTHON`, `.venv/bin/python`, or `python3`, in that order.
The compile sweep uses that same interpreter in one process, rather than
starting a different host `python3` for each source file.

`requirements-dev.txt` remains a compatibility pip install of the declared
extras, not a second CI environment. It does not enforce the lock.
`pyproject.toml` declares Python `>=3.12`; CI covers 3.12–3.14 on push to
`main`, `workflow_dispatch` and the weekly schedule, while `ci:hosted` pull
requests run one 3.12 `test` leg (the `gnn-conformance` job also runs on 3.12).
Local verification on this host covers the interpreter recorded in
the [generated metrics](_generated/gate_metrics.md), not the whole CI matrix.

## Arms

| Arm | Checks |
|---|---|
| `setup` | Synchronise the locked development and documentation extras |
| `lint` | Ruff check and format check on maintained Python; compile every tracked Python source |
| `test-fast` | `pytest -q -m "not gnn"`; no parser checkout needed |
| `test-full` | Prepare the pinned parser, then `pytest -q`; includes conformance tests |
| `docs` | Strict MkDocs build, relative links, generated index and metrics freshness |
| `gnn` | Prepare the pinned parser, strict specification validator, then `pytest -q -m gnn` |
| `metrics` | Measure the arms and refresh the generated metrics document |
| `gate` | `lint`, `test-fast`, `docs`, `gnn`; full coverage without repeated tests |

`test-fast` and `gnn` partition the suite using the declared `gnn` marker.
`test-full` is a standalone alternative, not an additional step in `gate` or CI.
It prepares the parser first so a missing checkout cannot silently turn the
full run into a skipped-parser run.

### No type-checking arm

No static type checker is configured in `pyproject.toml`, the dependency spec,
or CI. Annotations are documentation, not a mypy/pyright gate.

## Where the CI workflow defines each arm

| Job key | Display name | Python | Arms |
|---|---|---|---|
| `changes` | `changes` | runner default | PR path scope for `gnn-conformance`; runs no gate arm |
| `test` | `test` matrix | 3.12 on `ci:hosted` PRs; 3.12, 3.13, 3.14 on push/schedule/dispatch | `setup`, `test-fast` |
| `gnn-conformance` | `gnn conformance (pinned)` | 3.12 | `setup`, `lint`, `docs`, `test-fast`, `gnn` |

On pull requests every job is label-gated by `ci:hosted`, and
`gnn-conformance` additionally runs only when the PR changes `gnn/**`,
`gnn_conformance.py`, `tests/test_gnn_conformance.py`,
`scripts/validate_gnn_spec.py`, `active_infer_ants/agent.py`, `run.sh`,
`.github/GNN.md` or `.github/workflows/ci.yml`. The `changes` job computes that
PR path scope and is skipped on push, dispatch and schedule runs, which run
`gnn-conformance` unconditionally.

The primary interpreter now installs once for lint, docs, ordinary tests and
conformance, instead of provisioning the same project environment in two jobs.
Each compatibility matrix job has its own environment and resolves from the
same lock. Lint and docs run only once, and no CI job runs
`test-full` on top of its two constituent selections.

Both job definitions use the exact composite action
`ActiveInferenceInstitute/.github/.github/actions/setup-python-uv@7159e67315330aac8e414aebae0ad1e999a41448`
and pass `uv-version: "0.13.6"` so the installed uv matches the release
`./run.sh setup` requires (the composite action's own default is newer).
It installs uv and the requested Python and caches uv dependencies keyed by
`uv.lock`; it does not install this project. `./run.sh setup` owns that step.
The `gnn-conformance` job uses the pinned `actions/setup-node` action to select
Node.js 24 before running `gnn`, rather than relying on the runner's default.

## The GNN arm

The canonical pin is [`gnn/upstream.json`](https://github.com/ActiveInferenceInstitute/Active_InferAnts/blob/main/gnn/upstream.json), schema
`gnn-importer-pin/v1`: `ActiveInferenceInstitute/Generalized_Notation_Notation`
at `v6.0.0`, revision `fe5f9cc0d717e71e3855e0029843da4cc98ef3d4`.
[`.github/GNN.md`](https://github.com/ActiveInferenceInstitute/Active_InferAnts/blob/main/.github/GNN.md) records exactly what the
`gnn-conformance` job, displayed `gnn conformance (pinned)`, parses:
`gnn/gaussian_agent.gnn.md`. The pin's `spec_files` entry makes that the
authoritative list, so the check is not a repository-wide scan — the arm's own
provisioned GNN checkout under `.cache/gnn/` carries fixtures of its own. Its
extracted matrices and Gaussian posterior update are checked against
`active_infer_ants/agent.py`.

The shared GNN-FEP reader checks the pin, pointer and specification after
the standalone release bootstrap verifies the package against the published
source manifest. The [GNN–FEP contract](https://github.com/ActiveInferenceInstitute/Generalized_Notation_Notation/blob/main/docs/workflows/gnn-fep.md)
records the shared reader interface.

Both `gnn` and `test-full` prepare the parser in the same way:

- **`GNN_ROOT` unset:** reuse the verified owned cache at
  `.cache/gnn/<pin commit>`, or provision a fresh owned directory with
  `numpy`/`defusedxml` (the extractor) and `PyYAML` (the specification parser).
  An occupied, unusable cache is preserved; a new sibling is created instead.
  Initial acquisition needs network access; provision it before an offline gate.
- **`GNN_ROOT` set:** treat it as read-only. Verify the pinned commit and runtime
  (`GNN_PYTHON`, the checkout's `.venv`, or the project interpreter with
  `numpy`/`defusedxml`). Never fetch, install or delete inside it.

Both arms require the exact package source from the v6.0.0 manifest. They fetch
the two custody files from the immutable
[release assets](https://github.com/ActiveInferenceInstitute/Generalized_Notation_Notation/tree/e9fc507386259a6d04f45ae0e1e5991d0b0cec28).
For offline runs, set `GNN_BOOTSTRAP` and `GNN_SOURCE_MANIFEST` to local copies
of `gnn_bootstrap.py` and `v6.0.0-source-manifest.json`. The gate checks the
same published digests for local and downloaded files.

The agent validator extracts parser sources from the pinned commit with
`git archive`.

### GNN-FEP shared reader — adopted

The [GNN–FEP workflow contract](https://github.com/ActiveInferenceInstitute/Generalized_Notation_Notation/blob/main/docs/workflows/gnn-fep.md)
gives pin parsing, pin and pointer validation, and specification validation one
home in GNN's `src/gnn/importers.py`, called from the environment each member's
`gnn` arm already builds. This repository is in that member table, and its arm
now runs the reader before the checks:

```bash
./run.sh gnn
```

Adoption is staged by the pin, not by the date of the contract. The previous pin
— `v5.0.3`, revision `8f293d9ba810e6eda5c09842d9c7ed9ffa5f92c1` — predates
`src/gnn/importers.py` (added in `e6a9d3917`), so the reader could not run from
it; that is why the earlier migration pull request recorded a blocker instead of
a change. The shared-reader cutover advanced the pin to `v5.1.0`, revision
`75c834bd8519dc7b5adc4d24f16bf393cfd1ecdf`. It made these changes:

- `gnn_conformance.py`'s own pin reader (`Pin`, `load_pin`, `verify_pin`) is
  deleted; `pinned_revision()` calls `gnn.importers.read_pin` from the pinned
  checkout. The reader reports the findings the deleted code duplicated —
  `pin-missing`, `pin-unreadable`, `pin-commit-shape`, `pin-tag-mismatch`,
  `pin-repository-mismatch` and `pin-schema-unversioned` — plus the pointer
  codes the arm now requests.
- the pin-shape tests that exercised that code are deleted; one assertion
  remains, that the pin records the canonical upstream repository, tag and
  commit.
- `spec_files` is declared in the pin, so specification validation covers the
  specification this repository owns rather than every `*.gnn.md` under the
  tree.
- the reader runs first in the arm, then `scripts/validate_gnn_spec.py` and the
  `gnn`-marked tests, which assert what the reader cannot: that the extracted
  specification matches `active_infer_ants/agent.py`.

No reader is vendored, no unpinned working-tree source is substituted, and the
tag is still checked at acquisition: the arm fetches `refs/tags/<pin tag>` for
the pin's commit, so a tag that does not resolve to that commit fails the fetch
before any check runs.

## Lint surface

Maintained Python is `active_infer_ants/`, `tests/`, `scripts/`,
`gnn_conformance.py`, and pipeline phases `2_OPERATE/` through `6_API/`.
Ruff and its rule selection are explicit in `pyproject.toml` and the lock.
The multi-language corpus (`0_CONTEXT/`), research corpus (`1_PREPARE/`) and
third-party integrations (`9_OTHER/`) remain outside lint; the generated
metrics record their findings. Every tracked Python file still compiles in
`lint`. The pre-commit hook invokes `./run.sh lint`, not another Ruff version.

## Measured numbers

[`_generated/gate_metrics.md`](_generated/gate_metrics.md) is the single
generated document for arm wall times, selection counts, inventory and the
before/after comparison. The pre-change snapshot is stored in
`docs/_generated/gate_baseline.json`. Do not copy these numbers into prose.

```bash
# Before changing the gate:
python scripts/docgen/gate_metrics.py --write-baseline
# After changing it:
python scripts/docgen/doc_index.py --write
./run.sh metrics
```

The metrics writer returns nonzero if any measured arm fails. The docs arm
checks count freshness. For source-bound offline runs that must not rewrite
tracked files during execution, capture an arm-keyed JSON object first
(`seconds`, `exit`, and `detail` or raw `output` per arm), then publish it without
re-running the arms:

```bash
python scripts/docgen/gate_metrics.py --write --measurements /path/to/results.json
```

The same import option works with `--write-baseline`; capture that before
editing and import before changing HEAD. Measurements include arm subprocesses
but exclude environment setup and initial parser acquisition. One sample per
arm is an observation, not a statistical performance claim.
