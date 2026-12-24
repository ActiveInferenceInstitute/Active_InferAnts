# Active Inference in Java

A colony of ants that share an environment of food, pheromone and danger.

## Files

- [`AntColony.java`](AntColony.java): the ants, the colony and the demo
- [`run.sh`](run.sh): builds and runs the port

## Free energy

Perception minimizes variational free energy and planning minimizes expected free
energy, as defined in [FREE_ENERGY.md](../FREE_ENERGY.md). The run starts with
the agent on the shared reference model, and prints the same five lines as
[`free_energy_reference.py`](../free_energy_reference.py).

## Running

Needs Java 16 or later.

```bash
./run.sh
```

Each ant notices one cue at a time, drawn in proportion to its strength, and chooses
between foraging, returning, communicating and exploring.

## License

CC BY 4.0
