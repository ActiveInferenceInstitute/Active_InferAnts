// Compile ActiveInference.sol, deploy it to an in-memory EVM and run five
// perception-action cycles.

import { readFileSync } from 'node:fs';
import { createVM, runTx } from '@ethereumjs/vm';
import { createLegacyTx } from '@ethereumjs/tx';
import { createAccount, createAddressFromPrivateKey, hexToBytes } from '@ethereumjs/util';
import { Interface } from 'ethers';
import solc from 'solc';

const FILE = 'ActiveInference.sol';
const output = JSON.parse(solc.compile(JSON.stringify({
    language: 'Solidity',
    sources: { [FILE]: { content: readFileSync(new URL(FILE, import.meta.url), 'utf8') } },
    settings: {
        optimizer: { enabled: true },
        outputSelection: { '*': { '*': ['abi', 'evm.bytecode.object'] } }
    }
})));
const errors = (output.errors ?? []).filter(error => error.severity === 'error');
if (errors.length > 0) {
    throw new Error(errors.map(error => error.formattedMessage).join('\n'));
}
const contract = output.contracts[FILE].ActiveInference;
const abi = new Interface(contract.abi);

// A throwaway key for this in-memory chain; it controls nothing elsewhere.
const key = hexToBytes(`0x${'01'.repeat(32)}`);
const vm = await createVM();
await vm.stateManager.putAccount(
    createAddressFromPrivateKey(key), createAccount({ balance: 10n ** 24n }));

let nonce = 0n;
async function send(data, to) {
    const tx = createLegacyTx({ nonce, gasLimit: 10_000_000n, gasPrice: 10n, to, data }).sign(key);
    nonce += 1n;
    const result = await runTx(vm, { tx, skipBlockGasLimitValidation: true });
    if (result.execResult.exceptionError) {
        throw new Error(`Transaction failed: ${result.execResult.exceptionError.error}`);
    }
    return result;
}

const decimal = value => (Number(value) / 1e18).toFixed(4);
const list = values => `[${Array.from(values, decimal).join(', ')}]`;

const { createdAddress } = await send(`0x${contract.evm.bytecode.object}`);
console.log('Solidity Active Inference Demo');
for (const observation of [1, 2, 3, 1, 2]) {
    const { receipt } = await send(abi.encodeFunctionData('step', [observation]), createdAddress);
    const [, topics, data] = receipt.logs[0];
    const toHex = bytes => `0x${Buffer.from(bytes).toString('hex')}`;
    const { args } = abi.parseLog({ topics: topics.map(toHex), data: toHex(data) });
    console.log(`Cycle ${args.cycle}: Observation=${args.observation}, ` +
        `VFE=${decimal(args.variationalFreeEnergy)}, EFE=${list(args.expectedFreeEnergy)}, ` +
        `Action=${args.action}, Beliefs=${list(args.beliefs)}`);
}
