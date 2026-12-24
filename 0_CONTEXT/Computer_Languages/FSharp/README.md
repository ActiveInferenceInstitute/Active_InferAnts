# Active Inference in F#

A discrete active inference agent: exact belief updating, and a choice between two actions.

## Files

- [`ActiveInference.fs`](ActiveInference.fs): the agent and the demo
- [`ActiveInference.fsproj`](ActiveInference.fsproj): the project
- [`run.sh`](run.sh): builds and runs the port

## Free energy

Perception minimizes variational free energy and planning minimizes expected free
energy, as defined in [FREE_ENERGY.md](../FREE_ENERGY.md). The demo runs the agent on the shared
reference model and prints the same five lines as
[`free_energy_reference.py`](../free_energy_reference.py).

## Running

Needs the .NET SDK, version 8 or later.

```bash
./run.sh
```

## License

CC BY 4.0
