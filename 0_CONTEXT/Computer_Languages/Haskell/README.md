# Active Inference in Haskell

A discrete active inference agent and an ant colony on a grid, using only `base`.

## Files

- [`src/ActiveInference/Core.hs`](src/ActiveInference/Core.hs): the generative model and both free energies
- [`src/ActiveInference/Agent.hs`](src/ActiveInference/Agent.hs): the perception-action cycle
- [`src/ActiveInference/Environment.hs`](src/ActiveInference/Environment.hs): the ant colony
- [`app/Main.hs`](app/Main.hs): the demos
- [`package.yaml`](package.yaml): the package, for Stack or hpack
- [`run.sh`](run.sh): builds and runs the port

## Free energy

Perception minimizes variational free energy and planning minimizes expected free
energy, as defined in [FREE_ENERGY.md](../FREE_ENERGY.md). The run starts with
the agent on the shared reference model, and prints the same five lines as
[`free_energy_reference.py`](../free_energy_reference.py).

## Running

Needs GHC. The Stack package has not been checked.

```bash
./run.sh
```

## License

CC BY 4.0
