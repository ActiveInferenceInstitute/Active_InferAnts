/**
 * Type definitions for Active Inference implementation
 */

import type * as math from 'mathjs';
import type { ActiveInferenceAgent } from './ActiveInferenceAgent.js';

// Mathematical types
export type Matrix = math.Matrix;
export type Vector = math.Matrix;
export type Scalar = number;

// Agent configuration types
export interface AgentConfig {
    readonly nStates: number;
    readonly nObservations: number;
    readonly nActions: number;
    readonly learningRate: number;
    readonly precision: number;
}

// Generative model components
export interface GenerativeModel {
    readonly A: Matrix;  // Likelihood: p(o|s)
    readonly B: Matrix[]; // Transition: p(s'|s,a)
    readonly C: Vector;  // Log preferences: ln p(o), up to a constant
    readonly D: Vector;  // Prior beliefs: p(s)
}

// Belief state
export interface BeliefState {
    current: Vector;
    readonly prior: Vector;
    posterior: Vector;
}

// Action and observation types
export type Action = number;
export type Observation = number;
export type State = number;

// Expected free energy of an action: expected = -(pragmatic + epistemic)
export interface ExpectedFreeEnergy {
    readonly expected: number;
    readonly pragmatic: number;
    readonly epistemic: number;
}

// Agent history for analysis
export interface AgentHistory {
    readonly beliefs: Vector[];
    readonly actions: Action[];
    readonly observations: Observation[];
    readonly freeEnergy: number[];
    readonly timestamps: Date[];
}

// Environment types
export interface Position {
    readonly x: number;
    readonly y: number;
}

export interface PheromoneLevels {
    home: number;
    food: number;
}

export interface GridCell {
    food: number;
    obstacle: boolean;
    pheromones: PheromoneLevels;
}

export interface AntAgent {
    readonly id: number;
    position: Position;
    agent: ActiveInferenceAgent;
    carryingFood: boolean;
    energy: number;
}

// Environment configuration
export interface EnvironmentConfig {
    readonly gridSize: number;
    readonly nAnts: number;
    readonly foodSources: number;
    readonly pheromoneDecay: number;
    readonly maxSteps: number;
}

// Simulation results
export interface SimulationStep {
    readonly step: number;
    readonly totalPheromones: number;
    readonly foodCollected: number;
    readonly antPositions: Position[];
    readonly averageFreeEnergy: number;
    readonly timestamp: Date;
}

export interface SimulationResults {
    readonly steps: SimulationStep[];
    readonly finalState: EnvironmentState;
    readonly totalTime: number;
    readonly convergence: boolean;
}

export interface EnvironmentState {
    readonly grid: GridCell[][];
    readonly ants: ReadonlyArray<AntAgent>;
    readonly foodLocations: ReadonlyArray<Position>;
    readonly pheromoneGrid: PheromoneLevels[][];
}

// Error types
export class ActiveInferenceError extends Error {
    constructor(
        message: string,
        public readonly code: string,
        public readonly context?: Record<string, unknown>
    ) {
        super(message);
        this.name = 'ActiveInferenceError';
    }
}

export class BeliefUpdateError extends ActiveInferenceError {
    constructor(message: string, context?: Record<string, unknown>) {
        super(message, 'BELIEF_UPDATE_ERROR', context);
    }
}

export class PolicySelectionError extends ActiveInferenceError {
    constructor(message: string, context?: Record<string, unknown>) {
        super(message, 'POLICY_SELECTION_ERROR', context);
    }
}

// Utility types for type-safe operations
export type ReadonlyMatrix = Readonly<math.Matrix>;
export type ReadonlyVector = Readonly<math.Matrix>;

// Statistics reported by an agent's getStatistics()
export interface AgentStatistics {
    readonly message?: string;
    readonly totalSteps?: number;
    readonly averageFreeEnergy?: number;
    readonly actionDistribution?: Record<number, number>;
    readonly finalBeliefs?: number[];
    readonly observationDistribution?: Record<number, number>;
}
