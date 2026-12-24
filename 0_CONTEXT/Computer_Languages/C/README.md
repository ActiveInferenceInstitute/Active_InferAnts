# Active Inference in C

A discrete active inference agent, and a separate model of a teacher whose knowledge grows.

## Files

- [`Active_Inference.c`](Active_Inference.c): the agent and the demo
- [`teacher_model.c`](teacher_model.c): logistic knowledge growth; the demo does not use it
- [`run.sh`](run.sh): builds and runs the port

## Free energy

Perception minimizes variational free energy and planning minimizes expected free
energy, as defined in [FREE_ENERGY.md](../FREE_ENERGY.md). The run starts with
the agent on the shared reference model, and prints the same five lines as
[`free_energy_reference.py`](../free_energy_reference.py).

## Running

Needs a C compiler, such as GCC.

```bash
./run.sh
```

## License

CC BY 4.0
