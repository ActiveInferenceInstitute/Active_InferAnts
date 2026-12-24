# Active Inference in Scala

A discrete active inference agent on immutable collections.

## Files

- [`src/main/scala/ActiveInferenceAgent.scala`](src/main/scala/ActiveInferenceAgent.scala): the agent and the demos
- [`build.sbt`](build.sbt): the sbt build
- [`run.sh`](run.sh): builds and runs the port

## Free energy

Perception minimizes variational free energy and planning minimizes expected free
energy, as defined in [FREE_ENERGY.md](../FREE_ENERGY.md). The run starts with
the agent on the shared reference model, and prints the same five lines as
[`free_energy_reference.py`](../free_energy_reference.py).

## Running

Needs sbt, or `scalac` and `scala`. It has been checked with Scala 2.11 and `scalac`;
the sbt build has not been checked.

```bash
./run.sh
```

## Using the agent

```scala
val agent = new ActiveInferenceAgent(AgentConfig(nStates = 4, nObservations = 3, nActions = 2))
val (action, vfe) = agent.step(0)
val efe = agent.calculateExpectedFreeEnergy(action)
```

Observations and actions count from 0 here; the reference check prints them from 1.

A `GenerativeModel` as the second argument replaces the default model.

## License

CC BY 4.0
