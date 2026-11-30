# Tutorial: Analyzing Results

Using 3_MEASURE tools for statistical analysis of simulation outputs.

## Compute statistics

The `3_MEASURE/statistics.py` module exports
`EnhancedSimulationStatistics` for a tabular input with `category`,
`type`, `energy`, `food_collected`, and `simulation_steps` columns.
Use the category values `agents`, `food_sources`, and `nests`.
The analyzer's `compute_summary()` method returns a `SimulationSummary`
dataclass. Use `visualize(file_path)` to save a plot.

The local module is named `statistics.py`. When loading it in a Python
process that may also use the standard-library `statistics` module,
load the repository file explicitly under a distinct module name.

## Summarize structured records

The `summarize_simulation` function in `3_MEASURE/summarize.py` accepts
a mapping with `agents`, `food_sources`, `nests`, and `simulation_steps`.
Adapt your collected records to the `SimulationData` schema defined in
that module. Use `save_summary_to_file` or `save_summary_to_csv` to save
the returned summary.

## Using CategoryTheoryAnalyzer

```python
from categorization import CategoryTheoryAnalyzer

analyzer = CategoryTheoryAnalyzer()
# Build category graph from results
# Compose morphisms
# Extract functorial patterns
```

## Using PolyFunctor

```python
from poly_functor import ListFunctor, MaybeFunctor, TreeFunctor

# Apply transformations across different data structures
list_f = ListFunctor()
result = list_f.hmap(lambda x: x * 2, [1, 2, 3])  # [2, 4, 6]

maybe_f = MaybeFunctor()
result = maybe_f.hmap(lambda x: x + 1, None)  # None
result = maybe_f.hmap(lambda x: x + 1, 5)     # 6
```
