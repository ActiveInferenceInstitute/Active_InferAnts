# Active Inference in Ruby

A discrete active inference agent that can also learn its likelihood.

## Files

- [`active_inference_agent.rb`](active_inference_agent.rb): the agent and the demos
- [`run.sh`](run.sh): builds and runs the port

## Free energy

Perception minimizes variational free energy and planning minimizes expected free
energy, as defined in [FREE_ENERGY.md](../FREE_ENERGY.md). The run starts with
the agent on the shared reference model, and prints the same five lines as
[`free_energy_reference.py`](../free_energy_reference.py).

## Running

Needs Ruby 2.7 or later.

```bash
./run.sh
```

## Using the agent

```ruby
require_relative 'active_inference_agent'

agent = ActiveInferenceAgent.new(n_states: 4, n_observations: 3, n_actions: 2)
action = agent.step(0)
vfe = agent.calculate_variational_free_energy
efe = agent.calculate_expected_free_energy(action)
```

Observations and actions count from 0 here; the reference check prints them from 1.

`set_generative_model` replaces the default model, and `learn` reinforces the likelihood
of an observation in the most likely state.

## License

CC BY 4.0
