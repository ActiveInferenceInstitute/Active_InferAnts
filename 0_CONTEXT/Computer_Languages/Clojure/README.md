# Active Inference in Clojure

A discrete active inference agent: exact belief updating, and a choice between two actions.

## Files

- [`src/active_inference/core.clj`](src/active_inference/core.clj): the agent and the demo
- [`project.clj`](project.clj): the Leiningen project
- [`run.sh`](run.sh): builds and runs the port

## Free energy

Perception minimizes variational free energy and planning minimizes expected free
energy, as defined in [FREE_ENERGY.md](../FREE_ENERGY.md). The demo runs the agent on the shared
reference model and prints the same five lines as
[`free_energy_reference.py`](../free_energy_reference.py).

## Running

Needs the `clojure` command or Leiningen. No library besides Clojure is used.

```bash
./run.sh
```

## License

CC BY 4.0
