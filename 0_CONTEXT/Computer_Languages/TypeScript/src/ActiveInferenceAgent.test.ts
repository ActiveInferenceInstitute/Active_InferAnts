import { ActiveInferenceAgent } from './ActiveInferenceAgent.js';
import { AgentConfig, BeliefUpdateError, PolicySelectionError } from './types.js';

const config: AgentConfig = {
    nStates: 4,
    nObservations: 3,
    nActions: 4,
    learningRate: 0.1,
    uncertaintyWeight: 0.2,
    precision: 1.0
};

describe('ActiveInferenceAgent', () => {
    it('keeps two observations distinct in a one-state model even with the largest finite weight', () => {
        const agent = new ActiveInferenceAgent({
            ...config, nStates: 1, nObservations: 2, nActions: 1, uncertaintyWeight: Number.MAX_VALUE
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
        expect(score.epistemic).toBe(0);
        expect(score.expected).toBe(score.pragmatic);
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

    it.each([NaN, Infinity, -Infinity, -0.1])('rejects uncertainty weight %p', uncertaintyWeight => {
        expect(() => new ActiveInferenceAgent({ ...config, uncertaintyWeight })).toThrow(BeliefUpdateError);
    });

    it('rejects a finite weight above the three-state entropy limit', () => {
        expect(() => new ActiveInferenceAgent({
            ...config, nStates: 3, nObservations: 15, nActions: 2, uncertaintyWeight: 1.2e308
        })).toThrow(BeliefUpdateError);
    });

    it('keeps scores finite and distinguishes actions just below the weight limit', () => {
        const nStates = 3;
        const uncertaintyWeight = (Number.MAX_VALUE / Math.log2(nStates)) * (1 - Number.EPSILON);
        const agent = new ActiveInferenceAgent({ ...config, nStates, nObservations: 15, nActions: 2, uncertaintyWeight });

        const left = agent.calculateExpectedFreeEnergy(0);
        const right = agent.calculateExpectedFreeEnergy(1);
        expect(left.expected / uncertaintyWeight).toBeCloseTo(-left.epistemic, 12);
        expect(right.expected / uncertaintyWeight).toBeCloseTo(-right.epistemic, 12);
        expect(left.expected).toBeLessThan(right.expected);
        expect(agent.selectAction()).toBe(0);
    });

    it('scores the uniform exploration transition at the rounded weight limit', () => {
        // Eight states give exactly three bits for the uniform transition; MAX_VALUE / 3 rounds up.
        const nStates = 8;
        const uncertaintyWeight = Number.MAX_VALUE / Math.log2(nStates);
        const agent = new ActiveInferenceAgent({ ...config, nStates, nActions: 3, uncertaintyWeight });

        const exploration = agent.calculateExpectedFreeEnergy(2);
        expect(exploration.epistemic).toBe(3);
        expect(exploration.expected).toBe(-Number.MAX_VALUE);
        expect(agent.selectAction()).toBe(2);
    });

    it('bounds the uniform exploration score when five-state entropy rounds above its limit', () => {
        const nStates = 5;
        const maxEntropy = Math.log2(nStates);
        const uncertaintyWeight = Number.MAX_VALUE / maxEntropy;
        const agent = new ActiveInferenceAgent({ ...config, nStates, nActions: 3, uncertaintyWeight });

        const exploration = agent.calculateExpectedFreeEnergy(2);
        expect(exploration.epistemic).toBe(maxEntropy);
        expect(exploration.expected).toBe(-Number.MAX_VALUE);
        expect(agent.selectAction()).toBe(2);
    });

    it.each([NaN, Infinity, -Infinity, -0.1, 0])('rejects precision %p', precision => {
        expect(() => new ActiveInferenceAgent({ ...config, precision })).toThrow(PolicySelectionError);
    });

    it('retains its checked configuration when the caller mutates their copies', () => {
        const validConfig = { ...config, learningRate: 1, uncertaintyWeight: 0, precision: Number.MIN_VALUE };
        const input = { ...validConfig };
        const agent = new ActiveInferenceAgent(input);

        Object.assign(input, { nStates: 0, nObservations: 0, nActions: 0, learningRate: NaN });
        Object.assign(agent.getConfig(), { uncertaintyWeight: -1, precision: 0 });

        expect(agent.getConfig()).toEqual(validConfig);
        const action = agent.step(0);
        expect(action).toBeGreaterThanOrEqual(0);
        expect(action).toBeLessThan(validConfig.nActions);
    });
});
