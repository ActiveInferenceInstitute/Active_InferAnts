# Active Inference in Jock

A sketch of an active inference agent, and notes on Jock and Urbit.

**Nothing here runs.** [`active_inference.jock`](active_inference.jock) is written in a
notation close to Haskell, which is not the syntax of the Jock language, and `run.sh`
prints instructions for an Urbit ship without running the agent.

## Files

- [`active_inference.jock`](active_inference.jock): the sketch of the agent
- [`Active_Jockference.md`](Active_Jockference.md),
  [`Jock_Documentation.md`](Jock_Documentation.md) and
  [`Urbit_Active_Jockference.md`](Urbit_Active_Jockference.md): notes
- [`run.sh`](run.sh): prints how the port would be used

## Free energy

The formulas in the sketch follow [FREE_ENERGY.md](../FREE_ENERGY.md): perception
minimizes variational free energy and planning minimizes expected free energy. Nothing
has checked them by running, and the sketch uses its own model with three actions, not
the shared reference model. The notes use other formulas; they are not the definition.

## License

CC BY 4.0
