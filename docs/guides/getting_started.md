# Getting Started

## Prerequisites

- Python 3.12+ (matching `pyproject.toml`)
- The package installation below provides its Python dependencies.
- Install the `inferactively-pymdp` distribution only for the
  PyMDP example in `1_PREPARE/Things`. Its import name is `pymdp`.

## Quick Start (Python package)

The installable `active_infer_ants` package is the supported entry point:

```bash
# Clone the repository
git clone https://github.com/ActiveInferenceInstitute/Active_InferAnts.git
cd Active_InferAnts

# Create an environment and install the package and its CLI
python3 -m venv .venv
. .venv/bin/activate
python -m pip install -e .
```

```python
from active_infer_ants import InferenceModel

model = InferenceModel()
results = model.run(max_iterations=1000)
model.visualize(results)
```

A CLI demo is also available after installing the package:

```bash
active-inferants --iterations 100
```

For development and documentation checks, use the locked setup in the
[run guide](../RUN_GUIDE.md).

## Quick Start (multi-language orchestration)

```bash
# Show status of all language implementations
python3 0_CONTEXT/Computer_Languages/master_controller.py status

# Run a specific language implementation (e.g. Python)
python3 0_CONTEXT/Computer_Languages/master_controller.py run python
```

## Configuration

Edit `config.json` to customize simulation parameters:

```json
{
    "initial_values": {
        "sensory_input": 10,
        "prediction": 10,
        "learning_rate": 3,
        "precision": 5,
        "exploration_factor": 2
    },
    "max_iterations": 1000,
    "visualization_enabled": true
}
```

## A Note on the 2_OPERATE Pipeline

The `2_OPERATE/plan_Simulation.py → execute_Simulation.py →
render_Simulation.py` pipeline is wired to the `active_infer_ants` package and
the 2_OPERATE support modules (environment, data logging, performance
monitoring, reporting). It runs end-to-end and is covered by the integration
suite in `tests/test_simulation_pipeline.py`. For a quick simulation, either
use the `active_infer_ants` package above or run the pipeline:

```bash
cd 2_OPERATE
python3 plan_Simulation.py
python3 execute_Simulation.py
python3 render_Simulation.py
```

## Running a Language Implementation

Each language directory contains its own implementation and run script:

```bash
cd 0_CONTEXT/Computer_Languages/Python
./run.sh

# Or run the implementation directly
python3 Student_Teacher.py
```

## Next Steps

- [Running Simulations](running_simulations.md) — Advanced simulation configuration
- [Pipeline Overview](../architecture/pipeline_overview.md) — Understanding the 6-phase pipeline
- [Generative Model](../architecture/generative_model.md) — Mathematical foundations
