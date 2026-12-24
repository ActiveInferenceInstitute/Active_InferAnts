# Active Inference in C++

A discrete active inference agent, a single-agent demo and an ant colony on a grid.

## Files

- [`include/ActiveInferenceAgent.h`](include/ActiveInferenceAgent.h): the agent
- [`src/ActiveInferenceAgent.cpp`](src/ActiveInferenceAgent.cpp): its implementation
- [`src/main.cpp`](src/main.cpp): the demos and the ant colony
- [`CMakeLists.txt`](CMakeLists.txt): the build
- [`run.sh`](run.sh): builds and runs the port

## Free energy

Perception minimizes variational free energy and planning minimizes expected free
energy, as defined in [FREE_ENERGY.md](../FREE_ENERGY.md). The run starts with
the agent on the shared reference model, and prints the same five lines as
[`free_energy_reference.py`](../free_energy_reference.py).

## Running

Needs a C++17 compiler and CMake. No other library is used.

```bash
./run.sh
```

## Using the agent

```cpp
AgentConfig config;
config.nStates = 4;
config.nObservations = 3;
config.nActions = 2;

ActiveInferenceAgent agent(config);
int action = agent.step(0);
double vfe = agent.calculateVariationalFreeEnergy();
double efe = agent.calculateExpectedFreeEnergy(action).expected;
```

Observations and actions count from 0 here; the reference check prints them from 1.

`setGenerativeModel` replaces the default model. `calculateExpectedFreeEnergy` also
returns the pragmatic and the epistemic value. An observation out of range, or one that
the model gives no probability, throws a `BeliefUpdateError`.

## License

CC BY 4.0
