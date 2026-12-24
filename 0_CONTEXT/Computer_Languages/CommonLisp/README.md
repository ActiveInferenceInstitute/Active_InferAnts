# Active Inference in Common Lisp

A discrete active inference agent: exact belief updating, and a choice between two actions.

## Files

- [`active_inference.lisp`](active_inference.lisp): the agent and the demo
- [`run.sh`](run.sh): builds and runs the port

## Free energy

Perception minimizes variational free energy and planning minimizes expected free
energy, as defined in [FREE_ENERGY.md](../FREE_ENERGY.md). The demo runs the agent on the shared
reference model and prints the same five lines as
[`free_energy_reference.py`](../free_energy_reference.py).

## Running

Needs SBCL. `run.sh` also accepts CLISP and ECL, which have not been checked.

```bash
./run.sh
```

## License

CC BY 4.0
