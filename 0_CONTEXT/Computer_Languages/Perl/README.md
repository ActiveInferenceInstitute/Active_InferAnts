# Active Inference in Perl

Two separate programs that need only core modules.

## Files

- [`Perl_FreeEnergy.pl`](Perl_FreeEnergy.pl): a discrete active inference agent
- [`Perl_Agent.pl`](Perl_Agent.pl): a perception-action loop
- [`run.sh`](run.sh): builds and runs the port

## Free energy

Perception minimizes variational free energy and planning minimizes expected free
energy, as defined in [FREE_ENERGY.md](../FREE_ENERGY.md). That is
`Perl_FreeEnergy.pl`, which prints the same five lines as
[`free_energy_reference.py`](../free_energy_reference.py).

`Perl_Agent.pl` has no free energy: it draws perceptions, actions and next states from
fixed probability tables.

## Running

Needs Perl 5.

```bash
./run.sh
```

## License

CC BY 4.0
