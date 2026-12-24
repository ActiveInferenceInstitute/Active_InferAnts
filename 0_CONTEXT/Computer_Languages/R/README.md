# Active Inference in R

A discrete active inference agent and an ant colony on a grid, as R6 classes.

## Files

- [`active_inference.R`](active_inference.R): the agent, the ant colony and the demos
- [`run.sh`](run.sh): builds and runs the port

## Free energy

Perception minimizes variational free energy and planning minimizes expected free
energy, as defined in [FREE_ENERGY.md](../FREE_ENERGY.md). The run starts with
the agent on the shared reference model, and prints the same five lines as
[`free_energy_reference.py`](../free_energy_reference.py).

## Running

Needs R with the R6 package.

```bash
./run.sh
```

`Rscript active_inference.R single-agent` or `ant-colony` runs one demo. The results go
to `output/`. In R, observations and actions count from 1.

```r
agent <- ActiveInferenceAgent$new(n_states = 4, n_observations = 3, n_actions = 2)
action <- agent$step(1)
agent$calculate_vfe()
agent$calculate_efe(action)$expected
```

`set_generative_model` replaces the default model.

## License

CC BY 4.0
