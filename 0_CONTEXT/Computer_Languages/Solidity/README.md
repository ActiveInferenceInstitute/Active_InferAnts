# Active Inference in Solidity

A discrete active inference agent as a smart contract, in signed fixed-point arithmetic
with 18 decimals.

## Files

- [`ActiveInference.sol`](ActiveInference.sol): the contract
- [`run.js`](run.js): compiles the contract and runs it on an in-memory EVM
- [`run.sh`](run.sh): builds and runs the port

## Free energy

Perception minimizes variational free energy and planning minimizes expected free
energy, as defined in [FREE_ENERGY.md](../FREE_ENERGY.md). The demo runs the agent on the shared
reference model and prints the same five lines as
[`free_energy_reference.py`](../free_energy_reference.py).

## Running

Needs Node.js 22 or later and npm, which installs the compiler and the EVM.

```bash
./run.sh
```

## License

CC BY 4.0
