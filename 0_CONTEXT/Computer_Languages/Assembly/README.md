# Active Inference in x86-64 Assembly

A discrete active inference agent: exact belief updating, and a choice between two actions.

## Files

- [`active_inference.asm`](active_inference.asm): the agent and the demo
- [`run.sh`](run.sh): builds and runs the port

## Free energy

Perception minimizes variational free energy and planning minimizes expected free
energy, as defined in [FREE_ENERGY.md](../FREE_ENERGY.md). The demo runs the agent on the shared
reference model and prints the same five lines as
[`free_energy_reference.py`](../free_energy_reference.py).

## Running

Needs NASM, a C compiler to link with, and x86-64 Linux. The logarithm uses the x87
`fyl2x` instruction and the output uses `printf`. The code assumes that every belief is
positive, which holds for this model.

```bash
./run.sh
```

## License

CC BY 4.0
