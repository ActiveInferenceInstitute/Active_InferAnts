# Active Inference in Shell

A discrete active inference agent. Bash holds the state and awk does the arithmetic.

## Files

- [`Active_Shellference.sh`](Active_Shellference.sh): the agent and the simulation
- [`config.sh`](config.sh): the model and the observations
- [`run.sh`](run.sh): builds and runs the port

## Free energy

Perception minimizes variational free energy and planning minimizes expected free
energy, as defined in [FREE_ENERGY.md](../FREE_ENERGY.md). The demo runs the agent on the shared
reference model and prints the same five lines as
[`free_energy_reference.py`](../free_energy_reference.py).

## Running

Needs Bash 4.3 or later and awk.

```bash
./run.sh
```

## Configuration

[`config.sh`](config.sh) holds the actions, the prior, the log preferences, the
likelihood, the transitions and the observations. The script stops with an error if
their sizes do not fit together or a distribution does not sum to 1.

## License

CC BY 4.0
