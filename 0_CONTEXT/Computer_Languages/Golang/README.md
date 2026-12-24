# Active Inference in Go

Three separate programs.

## Files

- [`GoLang_FreeEnergy.go`](GoLang_FreeEnergy.go): a discrete active inference agent
- [`GoLang_Agent.go`](GoLang_Agent.go): an ant that moves between states
- [`GoLang_Thing.go`](GoLang_Thing.go): a perception-action loop on channels
- [`run.sh`](run.sh): builds and runs the port

## Free energy

Perception minimizes variational free energy and planning minimizes expected free
energy, as defined in [FREE_ENERGY.md](../FREE_ENERGY.md). That is
`GoLang_FreeEnergy.go`, which prints the same five lines as
[`free_energy_reference.py`](../free_energy_reference.py).

The other two programs have no free energy: they draw observations, actions and next
states from fixed probability tables.

## Running

Needs Go 1.21 or later. Each file is a separate program, so run one at a time, for
example `go run GoLang_FreeEnergy.go`.

```bash
./run.sh
```

## License

CC BY 4.0
