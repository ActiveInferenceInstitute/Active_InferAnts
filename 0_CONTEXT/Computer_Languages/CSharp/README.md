# Active Inference in C#

A discrete active inference agent, a single-agent demo and an ant colony on a grid.

## Files

- [`Program.cs`](Program.cs): the agent
- [`Demo.cs`](Demo.cs): the demos and the ant colony
- [`ActiveInference.csproj`](ActiveInference.csproj): the project
- [`run.sh`](run.sh): builds and runs the port

## Free energy

Perception minimizes variational free energy and planning minimizes expected free
energy, as defined in [FREE_ENERGY.md](../FREE_ENERGY.md). The run starts with
the agent on the shared reference model, and prints the same five lines as
[`free_energy_reference.py`](../free_energy_reference.py).

## Running

Needs the .NET SDK, version 8 or later. No NuGet package is used.

```bash
./run.sh
```

The single-agent demo writes its beliefs, actions and free energies to `output/`.

## License

CC BY 4.0
