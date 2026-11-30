# Tutorial: Running a Simulation

The repository's phases describe an operational architecture. To plan, run,
and render one simulation, use the executor in `2_OPERATE`. Install the
package using [Getting Started](../guides/getting_started.md) before trying
the commands below.

## Prepare and run

From the repository root, review the default settings and agent examples.

```bash
ls 1_PREPARE/configs
ls 1_PREPARE/Things
```

Start with a ten-step headless run. The executor uses `SimulationPlanner`
to build the simulation and `SimulationRenderer` to render the results.
The temporary output directory keeps each run's report together.

```bash
cd 2_OPERATE
MPLBACKEND=Agg python - <<'PY'
from tempfile import mkdtemp

from execute_Simulation import SimulationExecutor

output_dir = mkdtemp(prefix="inferants-")
executor = SimulationExecutor(
    visualization_interval=None,
    pause_duration=0.0,
    output_dir=output_dir,
    max_steps=10,
)
executor.run()
print(f"Report: {output_dir}/simulation_report.txt")
PY
```

For an interactive run with the default settings, run
`python execute_Simulation.py` from the same directory.

## Work with the results

The executor writes a text summary to `simulation_report.txt`. For separate
analysis, prepare the input schema required by the relevant `3_MEASURE`
module. `EnhancedSimulationStatistics` expects tabular data, and
`summarize_simulation` expects structured data with agent, food source,
nest, and simulation-step fields. See [Analyzing Results](analyzing_results.md)
for their inputs.

The reporting and follow-up modules take explicit task specifications.
Use `execute_report(ReportSpecification(...))` as an async call in
`4_REPORT` and `FollowUpExecutor(FollowUpSpecification(...))` in
`5_FOLLOWUP`. Supply the settings for your task before invoking them.

## Start the knowledge API

From the repository root, serve the API locally and visit
`http://localhost:8000/api/docs`.

```bash
python -m uvicorn Knowledge_API:app --app-dir 6_API
```
