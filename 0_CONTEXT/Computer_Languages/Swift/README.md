# Active Inference in Swift

A discrete active inference agent.

## Files

- [`ActiveInferenceAgent.swift`](ActiveInferenceAgent.swift): the agent and the demos
- [`Package.swift`](Package.swift): the package
- [`run.sh`](run.sh): builds and runs the port

## Free energy

Perception minimizes variational free energy and planning minimizes expected free
energy, as defined in [FREE_ENERGY.md](../FREE_ENERGY.md). The run starts with
the agent on the shared reference model, and is meant to print the same five lines as
[`free_energy_reference.py`](../free_energy_reference.py).

The port was written to the definition above, but no Swift compiler was available, so it
has **not been run** and its output has not been compared with the reference.

## Running

Needs Swift 5.9 or later.

```bash
./run.sh
```

Set `SWIFT_DIRECT_BUILD=1` to compile the same source with `swiftc` when Swift Package Manager is unavailable.

## Using the agent

```swift
let agent = ActiveInferenceAgent(config: AgentConfig(nStates: 4, nObservations: 3, nActions: 2))
let (action, vfe) = agent.step(observation: 0)
let efe = agent.calculateExpectedFreeEnergy(action: action)
```

Observations and actions count from 0 here; the reference check prints them from 1.

A `GenerativeModel` as the second argument replaces the default model.

## License

CC BY 4.0
