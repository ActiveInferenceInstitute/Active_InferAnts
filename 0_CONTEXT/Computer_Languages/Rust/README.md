# Active Inference in Rust

A discrete active inference agent on `ndarray` that also learns its likelihood and
transitions.

## Files

- [`src/main.rs`](src/main.rs): the agent and the simulation
- [`src/lib.rs`](src/lib.rs): the same code as a library
- [`src/error.rs`](src/error.rs): error types; the agent does not use them
- [`Cargo.toml`](Cargo.toml): the crate
- [`run.sh`](run.sh): builds and runs the port

## Free energy

Perception minimizes variational free energy and planning minimizes expected free
energy, as defined in [FREE_ENERGY.md](../FREE_ENERGY.md). The run starts with
the agent on the shared reference model, and prints the same five lines as
[`free_energy_reference.py`](../free_energy_reference.py).

## Running

Needs Rust and Cargo, which downloads the crates. `./run.sh --test` also runs the tests.

```bash
./run.sh
```

## Using the agent

```rust
let mut agent = ActiveInferenceAgent::with_model(model);
let action = agent.step(0, n_actions)?;
let vfe = agent.variational_free_energy(); // None before the first observation
let efe = agent.expected_free_energy(action);
```

Observations and actions count from 0 here; the reference check prints them from 1.

The files in `RustConfig/` and `RustThings/` are sketches outside the crate. They are not
compiled and have **not been checked**.

## License

CC BY 4.0
