# Active Inference in MATLAB/Octave

A discrete active inference agent that can also learn its likelihood.

## Files

- [`ActiveInferenceAgent.m`](ActiveInferenceAgent.m): the agent
- [`demo.m`](demo.m): the demo
- [`run.sh`](run.sh): builds and runs the port

## Free energy

Perception minimizes variational free energy and planning minimizes expected free
energy, as defined in [FREE_ENERGY.md](../FREE_ENERGY.md). The run starts with
the agent on the shared reference model, and prints the same five lines as
[`free_energy_reference.py`](../free_energy_reference.py).

## Running

Needs MATLAB or GNU Octave. It has been checked with Octave, not with MATLAB.

```bash
./run.sh
```

```matlab
agent = ActiveInferenceAgent(4, 3, 2);  % states, observations, actions
[agent, action] = agent.step(1);
vfe = agent.calculateVariationalFreeEnergy();
efe = agent.calculateExpectedFreeEnergy(action);
```

`setGenerativeModel` replaces the default model, and `plotBeliefs` plots the beliefs
over time.

## License

CC BY 4.0
