# Active Inference in Odin

A discrete active inference agent: exact belief updating, and a choice between two actions.

## Files

- [`active_inference.odin`](active_inference.odin): the agent and the demo
- [`run.sh`](run.sh): builds and runs the port

## Free energy

Perception minimizes variational free energy and planning minimizes expected free
energy, as defined in [FREE_ENERGY.md](../FREE_ENERGY.md). The demo is meant to print the same
five lines as
[`free_energy_reference.py`](../free_energy_reference.py).

The port was written to the definition above, but no Odin compiler was available, so it
has **not been run** and its output has not been compared with the reference.

## Running

Needs the Odin compiler.

```bash
./run.sh
```

## License

CC BY 4.0
