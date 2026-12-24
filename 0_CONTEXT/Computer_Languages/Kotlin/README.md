# Active Inference in Kotlin

A discrete active inference agent, using only the standard library.

## Files

- [`src/main/kotlin/com/activeinference/ActiveInference.kt`](src/main/kotlin/com/activeinference/ActiveInference.kt): the agent
- [`src/main/kotlin/com/activeinference/Main.kt`](src/main/kotlin/com/activeinference/Main.kt): the demos
- [`build.gradle.kts`](build.gradle.kts): the Gradle build
- [`run.sh`](run.sh): builds and runs the port

## Free energy

Perception minimizes variational free energy and planning minimizes expected free
energy, as defined in [FREE_ENERGY.md](../FREE_ENERGY.md). The run starts with
the agent on the shared reference model, and prints the same five lines as
[`free_energy_reference.py`](../free_energy_reference.py).

## Running

Needs Java and `kotlinc`. `run.sh` uses Gradle when `kotlinc` is missing; the Gradle
build has not been checked.

```bash
./run.sh
```

## License

CC BY 4.0
