# Cross-Language Tests

Testing the registered language implementations for correctness and consistency.

## Test Infrastructure

| Script | Purpose |
|--------|---------|
| `test_suite.py` | Correctness tests across all languages |
| `benchmark_suite.py` | Performance benchmarks |
| `run_all.sh` | Sequential execution of all implementations |
| `status_dashboard.sh` | Visual test status dashboard |

## Test Criteria

`tests/test_free_energy_reference.py` runs each port whose tools are installed and compares
its variational free energies, expected free energies, actions and beliefs with
[`free_energy_reference.py`](../../0_CONTEXT/Computer_Languages/free_energy_reference.py).
Ports that download packages are skipped unless `LANGUAGE_PORT_DOWNLOADS=1` is set. The
[language table](../../0_CONTEXT/Computer_Languages/README.md#language-implementations)
says which ports have been checked.

A complete port should meet these criteria:

1. **Matrix initialization** — A/B/C/D have correct shapes and values
2. **Belief updating** — Posterior matches the reference within tolerance
3. **Action selection** — Selected action agrees with reference for identical inputs
4. **Free energies** — Variational and expected free energy match the reference
5. **Exit code** — Process exits cleanly with code 0

## Results

Results stored in `0_CONTEXT/Computer_Languages/test_results/`.
