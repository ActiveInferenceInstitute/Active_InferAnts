# Active Inference in PHP

A discrete active inference agent that can also learn its likelihood.

## Files

- [`ActiveInferenceAgent.php`](ActiveInferenceAgent.php): the agent and the demos
- [`run.sh`](run.sh): builds and runs the port

## Free energy

Perception minimizes variational free energy and planning minimizes expected free
energy, as defined in [FREE_ENERGY.md](../FREE_ENERGY.md). The run starts with
the agent on the shared reference model, and prints the same five lines as
[`free_energy_reference.py`](../free_energy_reference.py).

## Running

Needs PHP 8.0 or later. No package is used.

```bash
./run.sh
```

## Using the agent

```php
require 'ActiveInferenceAgent.php';

$agent = new ActiveInferenceAgent(4, 3, 2); // states, observations, actions
$action = $agent->step(0);
$vfe = $agent->calculateVariationalFreeEnergy();
$efe = $agent->calculateExpectedFreeEnergy($action);
```

Observations and actions count from 0 here; the reference check prints them from 1.

`setGenerativeModel` replaces the default model.

## License

CC BY 4.0
