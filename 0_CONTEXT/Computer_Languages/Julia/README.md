# Active Inference in Julia

A discrete active inference agent and a colony that walks from the nest to the food.

## Files

- [`Julia_InferAnts.jl`](Julia_InferAnts.jl): the agent and the demos, using only the standard library
- [`run.sh`](run.sh): builds and runs the port

## Free energy

Perception minimizes variational free energy and planning minimizes expected free
energy, as defined in [FREE_ENERGY.md](../FREE_ENERGY.md). The run starts with
the agent on the shared reference model, and prints the same five lines as
[`free_energy_reference.py`](../free_energy_reference.py).

## Running

Needs Julia 1.7 or later.

```bash
./run.sh
```

## Other experiments

These files are separate from the agent above and need packages such as RxInfer. They
have **not been checked**; `./run.sh --experiments` tries the first two.

- `RxInfer_Agent_Model.jl` and `RxInfer.jl`: a grid world for RxInfer
- `SideCar/`: a mountain car
- `Category_Theory_Julia/`: category theory sketches
- `Visualization/`: TikZ figures
- `Clone_Julia_Repo.jl`: clones a repository

## License

CC BY 4.0
