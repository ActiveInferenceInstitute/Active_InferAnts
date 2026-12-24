import { ActiveInferenceAgent } from './ActiveInferenceAgent.js';
import { runReferenceCheck } from './demos/reference-check.js';
import { AgentConfig, BeliefUpdateError, PolicySelectionError } from './types.js';

const config: AgentConfig = {
    nStates: 4,
    nObservations: 3,
    nActions: 4,
    learningRate: 0.1,
    precision: 1.0
};

describe('ActiveInferenceAgent', () => {
    it('keeps two observations distinct in a one-state model', () => {
        const agent = new ActiveInferenceAgent({
            ...config, nStates: 1, nObservations: 2, nActions: 1
        });
        const { A } = agent.getGenerativeModel();
        const preferred = A.get([0, 0]) as number;
        const other = A.get([1, 0]) as number;

        expect(A.size()).toEqual([2, 1]);
        expect(other).toBeGreaterThanOrEqual(0);
        expect(preferred).toBeGreaterThan(other);
        expect(preferred + other).toBeCloseTo(1, 12);
        expect(agent.updateBeliefs(0).toArray()).toEqual([[1]]);
        const score = agent.calculateExpectedFreeEnergy(0);
        // One state leaves nothing to learn, so only the preferences count.
        expect(score.epistemic).toBeCloseTo(0, 12);
        expect(score.expected).toBeCloseTo(-score.pragmatic, 12);
        expect(agent.selectAction()).toBe(0);
    });

    it.each([
        { nStates: 4, nObservations: 3 },
        { nStates: 2, nObservations: 3 }
    ])('preserves model orientation with $nStates states and $nObservations observations', dimensions => {
        const { nStates, nObservations } = dimensions;
        const agent = new ActiveInferenceAgent({ ...config, ...dimensions });
        const { A, B, C, D } = agent.getGenerativeModel();

        expect(A.size()).toEqual([nObservations, nStates]);
        for (let state = 0; state < nStates; state++) {
            let total = 0;
            for (let obs = 0; obs < nObservations; obs++) {
                const probability = A.get([obs, state]) as number;
                expect(probability).toBeGreaterThanOrEqual(0);
                total += probability;
            }
            expect(total).toBeCloseTo(1, 12);
        }

        expect(B).toHaveLength(config.nActions);
        for (const [action, transition] of B.entries()) {
            expect(transition.size()).toEqual([nStates, nStates]);
            for (const row of transition.toArray() as number[][]) {
                expect(row.reduce((total, probability) => total + probability, 0)).toBeCloseTo(1, 12);
            }
            if (action === 0) {
                expect(transition.get([1, 0])).toBeGreaterThan(transition.get([0, 1]));
            }
        }
        expect(C.size()).toEqual([1, nObservations]);
        expect(D.size()).toEqual([1, nStates]);

        // Observation zero has a positive diagonal likelihood, even at the noise bounds.
        let expected = D.toArray()[0] as number[];
        for (let repeat = 0; repeat < 2; repeat++) {
            const weights = expected.map((prior, state) => prior * (A.get([0, state]) as number));
            const evidence = weights.reduce((total, weight) => total + weight, 0);
            expected = weights.map(weight => weight / evidence);

            const posterior = agent.updateBeliefs(0);
            expect(posterior.size()).toEqual([1, nStates]);
            for (const [state, probability] of expected.entries()) {
                expect(posterior.get([0, state])).toBeCloseTo(probability, 12);
            }
        }
    });

    it('records a full perception-action step with an in-range action', () => {
        const agent = new ActiveInferenceAgent(config);

        const action = agent.step(2);
        const history = agent.getHistory();
        const statistics = agent.getStatistics();

        expect(action).toBeGreaterThanOrEqual(0);
        expect(action).toBeLessThan(config.nActions);
        expect(history.actions).toEqual([action]);
        expect(history.observations).toEqual([2]);
        expect(history.beliefs).toHaveLength(1);
        expect(statistics.totalSteps).toBe(1);
    });

    it('reports finite free energy components', () => {
        const agent = new ActiveInferenceAgent(config);
        agent.step(0);

        const expectedFreeEnergy = agent.calculateExpectedFreeEnergy(1);

        expect(Number.isFinite(agent.calculateVariationalFreeEnergy())).toBe(true);
        expect(Number.isFinite(expectedFreeEnergy.expected)).toBe(true);
        expect(Number.isFinite(expectedFreeEnergy.pragmatic)).toBe(true);
        expect(Number.isFinite(expectedFreeEnergy.epistemic)).toBe(true);
    });

    describe.each([
        { dimension: 'nStates', error: BeliefUpdateError },
        { dimension: 'nObservations', error: BeliefUpdateError },
        { dimension: 'nActions', error: PolicySelectionError }
    ])('$dimension', ({ dimension, error }) => {
        it.each([0, -1, NaN, Infinity, -Infinity, 1.5, Number.MAX_SAFE_INTEGER + 1])(
            'rejects invalid count %p', value => {
                expect(() => new ActiveInferenceAgent({ ...config, [dimension]: value })).toThrow(error);
            }
        );
    });

    it.each([NaN, Infinity, -Infinity, -0.1, 0, 1.1])('rejects learning rate %p', learningRate => {
        expect(() => new ActiveInferenceAgent({ ...config, learningRate })).toThrow(BeliefUpdateError);
    });

    it('matches the reference free energies', () => {
        // The same numbers as free_energy_reference.py in the languages directory.
        const cycles = runReferenceCheck(() => undefined);
        const expected = [
            { vfe: 1.1239, efe: [0.9033, 0.7093], action: 2 },
            { vfe: 0.6524, efe: [0.7634, 0.9542], action: 1 },
            { vfe: 1.6997, efe: [0.7739, 0.9279], action: 1 },
            { vfe: 1.8708, efe: [0.7841, 0.7999], action: 1 },
            { vfe: 1.0376, efe: [0.7843, 0.8338], action: 1 }
        ];

        expect(cycles).toHaveLength(expected.length);
        for (const [i, cycle] of cycles.entries()) {
            expect(cycle.vfe).toBeCloseTo(expected[i]!.vfe, 4);
            cycle.efe.forEach((g, action) => expect(g).toBeCloseTo(expected[i]!.efe[action]!, 4));
            expect(cycle.action).toBe(expected[i]!.action);
        }
    });

    it('needs an observation before it has a variational free energy', () => {
        expect(() => new ActiveInferenceAgent(config).calculateVariationalFreeEnergy()).toThrow(BeliefUpdateError);
    });

    it('rejects a generative model of other dimensions', () => {
        const model = new ActiveInferenceAgent(config).getGenerativeModel();
        expect(() => new ActiveInferenceAgent({ ...config, nStates: 3 }, model)).toThrow(BeliefUpdateError);
    });

    it.each([NaN, Infinity, -Infinity, -0.1, 0])('rejects precision %p', precision => {
        expect(() => new ActiveInferenceAgent({ ...config, precision })).toThrow(PolicySelectionError);
    });

    it('retains its checked configuration when the caller mutates their copies', () => {
        const validConfig = { ...config, learningRate: 1, precision: Number.MIN_VALUE };
        const input = { ...validConfig };
        const agent = new ActiveInferenceAgent(input);

        Object.assign(input, { nStates: 0, nObservations: 0, nActions: 0, learningRate: NaN });
        Object.assign(agent.getConfig(), { learningRate: -1, precision: 0 });

        expect(agent.getConfig()).toEqual(validConfig);
        const action = agent.step(0);
        expect(action).toBeGreaterThanOrEqual(0);
        expect(action).toBeLessThan(validConfig.nActions);
    });
});
