import * as math from 'mathjs';
import { ActiveInferenceAgent } from '../ActiveInferenceAgent.js';

export interface ReferenceCycle {
    readonly vfe: number;
    readonly efe: number[];
    readonly action: number;
    readonly beliefs: number[];
}

/**
 * Run the agent on the model of ../../../FREE_ENERGY.md. Observations and actions
 * are reported counting from 1.
 */
export function runReferenceCheck(print: (line: string) => void = console.log): ReferenceCycle[] {
    const transition = (stay: number): number[][] =>
        Array.from({ length: 4 }, (_, from) =>
            Array.from({ length: 4 }, (_, to) => (to === from ? stay : to === (from + 1) % 4 ? 1 - stay : 0))
        );
    const agent = new ActiveInferenceAgent(
        { nStates: 4, nObservations: 3, nActions: 2, learningRate: 0.1, precision: 1 },
        {
            A: math.matrix([[0.8, 0.1, 0.1, 0.3], [0.1, 0.8, 0.1, 0.4], [0.1, 0.1, 0.8, 0.3]]),
            B: [math.matrix(transition(0.9)), math.matrix(transition(0.1))],
            C: math.matrix([[0, 0.5, 0]]),
            D: math.matrix([[0.25, 0.25, 0.25, 0.25]])
        }
    );
    const list = (values: number[]): string => `[${values.map(v => v.toFixed(4)).join(', ')}]`;

    print('Reference check (see FREE_ENERGY.md):');
    return [1, 2, 3, 1, 2].map((observation, i) => {
        const action = agent.step(observation - 1) + 1;
        const vfe = agent.calculateVariationalFreeEnergy();
        const efe = [0, 1].map(a => agent.calculateExpectedFreeEnergy(a).expected);
        const beliefs = agent.getBeliefState().current.toArray()[0] as number[];
        print(`Cycle ${i + 1}: Observation=${observation}, VFE=${vfe.toFixed(4)}, ` +
            `EFE=${list(efe)}, Action=${action}, Beliefs=${list(beliefs)}`);
        return { vfe, efe, action, beliefs };
    });
}
