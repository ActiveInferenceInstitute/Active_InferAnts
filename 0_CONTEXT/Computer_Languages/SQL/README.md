# Active Inference in SQL

A discrete active inference agent in SQLite. Inserting an observation runs one
perception-action cycle through a trigger.

## Files

- [`SQL.sql`](SQL.sql): the model, the views, the trigger and the demo
- [`run.sh`](run.sh): builds and runs the port

## Free energy

Perception minimizes variational free energy and planning minimizes expected free
energy, as defined in [FREE_ENERGY.md](../FREE_ENERGY.md). The demo runs the agent on the shared
reference model and prints the same five lines as
[`free_energy_reference.py`](../free_energy_reference.py).

## Running

Needs the `sqlite3` command, version 3.35 or later, built with its math functions.
PostgreSQL and MySQL cannot run the script.

```bash
./run.sh
```

## License

CC BY 4.0
