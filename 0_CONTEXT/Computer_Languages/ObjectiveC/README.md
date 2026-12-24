# Active Inference in Objective-C

A discrete active inference agent: exact belief updating, and a choice between two actions.

## Files

- [`active_inference.m`](active_inference.m): the agent and the demo
- [`run.sh`](run.sh): builds and runs the port

## Free energy

Perception minimizes variational free energy and planning minimizes expected free
energy, as defined in [FREE_ENERGY.md](../FREE_ENERGY.md). The demo runs the agent on the shared
reference model and prints the same five lines as
[`free_energy_reference.py`](../free_energy_reference.py).

## Running

Needs the Xcode Command Line Tools on macOS, or clang, GCC's Objective-C runtime and
GNUstep Base elsewhere. It has been checked with GNUstep on Linux, not on macOS.

```bash
./run.sh
```

## License

CC BY 4.0
