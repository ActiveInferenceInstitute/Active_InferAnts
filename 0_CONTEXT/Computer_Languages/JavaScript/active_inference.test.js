/**
 * Tests for Active Inference Agent Implementation
 *
 * Validates core algorithmic correctness:
 * - Agent creation and initialization
 * - Belief update normalization
 * - Action selection bounds
 * - Free energy computation
 * - History tracking and reset
 */

import assert from 'node:assert/strict';
import { jest, test } from '@jest/globals';

import { ActiveInferenceAgent } from './active_inference.js';
import {
    analyzeAgentBehavior, demonstrateBeliefUpdating, runAntColonyDemo, runReferenceCheck, runSingleAgentDemo
} from './ant_colony_demo.js';

test('Agent creation with defaults', () => {
    const agent = new ActiveInferenceAgent();
    assert(agent.nStates === 3, `nStates=${agent.nStates}, expected 3`);
    assert(agent.nObservations === 3, `nObservations=${agent.nObservations}, expected 3`);
    assert(agent.nActions === 3, `nActions=${agent.nActions}, expected 3`);
});

test('Agent creation with custom config', () => {
    const agent = new ActiveInferenceAgent({ nStates: 5, nObservations: 4, nActions: 3 });
    assert(agent.nStates === 5, `nStates=${agent.nStates}, expected 5`);
    assert(agent.nObservations === 4, `nObservations=${agent.nObservations}, expected 4`);
});

test('Belief update normalization', () => {
    const agent = new ActiveInferenceAgent();
    agent.updateBeliefs(0);
    const beliefs = agent.getBeliefs();
    // Sum should be approximately 1
    let sum = 0;
    for (let i = 0; i < beliefs.size()[1]; i++) {
        sum += beliefs.get([0, i]);
    }
    assert(Math.abs(sum - 1.0) < 1e-8, `Belief sum=${sum}, expected ~1.0`);
});

test('Action selection returns valid index', () => {
    const agent = new ActiveInferenceAgent();
    agent.updateBeliefs(0);
    const action = agent.selectAction();
    assert(Number.isInteger(action), `Action is not integer: ${action}`);
    assert(action >= 0 && action < agent.nActions, `Action ${action} out of range [0, ${agent.nActions})`);
});

test('Step returns valid action', () => {
    const agent = new ActiveInferenceAgent();
    const action = agent.step(0);
    assert(Number.isInteger(action), `Step returned non-integer: ${action}`);
    assert(action >= 0 && action < agent.nActions, `Action ${action} out of range`);
});

test('History tracks data', () => {
    const agent = new ActiveInferenceAgent();
    agent.step(0);
    agent.step(1);
    const history = agent.getHistory();
    assert(history.observations.length === 2, `Expected 2 observations, got ${history.observations.length}`);
    assert(history.actions.length === 2, `Expected 2 actions, got ${history.actions.length}`);
    assert(history.freeEnergy.length === 2, `Expected 2 FE values, got ${history.freeEnergy.length}`);
});

test('Reset clears history', () => {
    const agent = new ActiveInferenceAgent();
    agent.step(0);
    agent.step(1);
    agent.reset();
    const history = agent.getHistory();
    assert(history.observations.length === 0, 'Observations not cleared');
    assert(history.actions.length === 0, 'Actions not cleared');
});

test('Free energy is finite', () => {
    const agent = new ActiveInferenceAgent();
    agent.updateBeliefs(0);
    const fe = agent.calculateVariationalFreeEnergy();
    assert(Number.isFinite(fe), `Free energy is not finite: ${fe}`);
});

test('Expected free energy finite for all actions', () => {
    const agent = new ActiveInferenceAgent();
    for (let action = 0; action < agent.nActions; action++) {
        const efe = agent.calculateExpectedFreeEnergy(action);
        assert(Number.isFinite(efe), `EFE for action ${action} is not finite: ${efe}`);
    }
});

test('Multiple simulation steps', () => {
    const agent = new ActiveInferenceAgent();
    for (let i = 0; i < 20; i++) {
        const obs = i % agent.nObservations;
        agent.step(obs);
    }
    const history = agent.getHistory();
    assert(history.actions.length === 20, `Expected 20 actions, got ${history.actions.length}`);
});

test('Likelihood is a distribution over observations for each state', () => {
    const agent = new ActiveInferenceAgent({ nStates: 4, nObservations: 3 });
    const likelihood = agent.A.toArray();
    for (let state = 0; state < 4; state++) {
        const sum = likelihood.reduce((total, row) => total + row[state], 0);
        assert(Math.abs(sum - 1.0) < 1e-12, `P(o|s=${state}) sums to ${sum}`);
    }
});

test('Free energy of an exact posterior is the surprise of the observation', () => {
    const agent = new ActiveInferenceAgent({ nStates: 4, nObservations: 3 });
    const row = agent.A.toArray()[2];
    const evidence = agent.D.toArray()[0].reduce((sum, prior, state) => sum + prior * row[state], 0);
    agent.updateBeliefs(2);
    assert(Math.abs(agent.calculateVariationalFreeEnergy() + Math.log(evidence)) < 1e-12);
});

test('Free energies match the reference model', () => {
    // The same numbers as free_energy_reference.py in the parent directory.
    const cycles = runReferenceCheck(() => {});
    const expected = [
        [1.1239, [0.9033, 0.7093], 2],
        [0.6524, [0.7634, 0.9542], 1],
        [1.6997, [0.7739, 0.9279], 1],
        [1.8708, [0.7841, 0.7999], 1],
        [1.0376, [0.7843, 0.8338], 1]
    ];
    assert.equal(cycles.length, expected.length);
    cycles.forEach(({ vfe, efe, action }, i) => {
        const [expectedVfe, expectedEfe, expectedAction] = expected[i];
        assert(Math.abs(vfe - expectedVfe) < 1e-4);
        efe.forEach((g, a) => assert(Math.abs(g - expectedEfe[a]) < 1e-4));
        assert.equal(action, expectedAction);
    });
});

test('Free energy needs an observation', () => {
    assert.throws(() => new ActiveInferenceAgent().calculateVariationalFreeEnergy(), /observation/);
});

test('State and observation counts can differ', () => {
    for (const [nStates, nObservations] of [[4, 3], [3, 4], [2, 5]]) {
        const agent = new ActiveInferenceAgent({ nStates, nObservations, nActions: nStates });
        for (let obs = 0; obs < nObservations; obs++) {
            agent.step(obs);
        }
        const history = agent.getHistory();
        assert(history.freeEnergy.every(Number.isFinite));
        assert(history.beliefs.every(([b]) => Math.abs(b.reduce((x, y) => x + y, 0) - 1) < 1e-8));
    }
});

test('Every demo runs to the end', () => {
    const log = jest.spyOn(console, 'log').mockImplementation(() => {});
    try {
        runSingleAgentDemo();
        runAntColonyDemo();
        analyzeAgentBehavior();
        demonstrateBeliefUpdating();
        assert(log.mock.calls.length > 0);
    } finally {
        log.mockRestore();
    }
});
