// Active Inference Implementation in Odin
//
// Perception minimizes variational free energy and planning minimizes expected
// free energy, as defined in ../FREE_ENERGY.md.

package main

import "core:fmt"
import "core:math"

NUM_STATES :: 4
NUM_OBSERVATIONS :: 3
NUM_ACTIONS :: 2

Beliefs :: [NUM_STATES]f64

Active_Inference_Agent :: struct {
    beliefs:  Beliefs,
    prior:    Beliefs,
    // P(o|s), one row per observation
    a_matrix: [NUM_OBSERVATIONS][NUM_STATES]f64,
    // Per action: probability of staying, and of moving to the next state
    b_matrix: [NUM_ACTIONS][2]f64,
    // Log preferences over observations
    c_vector: [NUM_OBSERVATIONS]f64,
}

create_agent :: proc() -> Active_Inference_Agent {
    return Active_Inference_Agent{
        beliefs = {0.25, 0.25, 0.25, 0.25},
        prior = {0.25, 0.25, 0.25, 0.25},
        a_matrix = {
            {0.8, 0.1, 0.1, 0.3},
            {0.1, 0.8, 0.1, 0.4},
            {0.1, 0.1, 0.8, 0.3},
        },
        b_matrix = {
            {0.9, 0.1},
            {0.1, 0.9},
        },
        c_vector = {0.0, 0.5, 0.0},
    }
}

// Exact posterior q(s) proportional to P(o|s) p(s)
update_beliefs :: proc(agent: ^Active_Inference_Agent, observation: int) {
    total: f64 = 0.0
    for s in 0..<NUM_STATES {
        agent.beliefs[s] = agent.a_matrix[observation - 1][s] * agent.prior[s]
        total += agent.beliefs[s]
    }
    for s in 0..<NUM_STATES {
        agent.beliefs[s] /= total
    }
}

// Perception: F = E_q[ln q(s) - ln p(s) - ln P(o|s)]
calculate_variational_free_energy :: proc(agent: ^Active_Inference_Agent, observation: int) -> f64 {
    vfe: f64 = 0.0
    for s in 0..<NUM_STATES {
        q := agent.beliefs[s]
        if q > 0.0 {
            vfe += q * (math.ln(q) - math.ln(agent.prior[s]) - math.ln(agent.a_matrix[observation - 1][s]))
        }
    }
    return vfe
}

// q(s'|a)
predict_beliefs :: proc(agent: ^Active_Inference_Agent, action: int) -> Beliefs {
    stay := agent.b_matrix[action - 1][0]
    advance := agent.b_matrix[action - 1][1]
    predicted: Beliefs
    for s in 0..<NUM_STATES {
        previous := agent.beliefs[(s + NUM_STATES - 1) % NUM_STATES]
        predicted[s] = stay * agent.beliefs[s] + advance * previous
    }
    return predicted
}

// Planning: G(a) = KL[q(o|a) || p(o)] + E_q(s'|a)[H[P(o|s')]]
calculate_expected_free_energy :: proc(agent: ^Active_Inference_Agent, action: int) -> f64 {
    predicted := predict_beliefs(agent, action)
    norm: f64 = 0.0
    for c in agent.c_vector {
        norm += math.exp(c)
    }
    risk: f64 = 0.0
    ambiguity: f64 = 0.0
    for o in 0..<NUM_OBSERVATIONS {
        q_o: f64 = 0.0
        for s in 0..<NUM_STATES {
            likelihood := agent.a_matrix[o][s]
            q_o += likelihood * predicted[s]
            ambiguity -= predicted[s] * likelihood * math.ln(likelihood)
        }
        risk += q_o * (math.ln(q_o) - (agent.c_vector[o] - math.ln(norm)))
    }
    return risk + ambiguity
}

// One perception-action cycle; the predicted beliefs become the next prior.
step :: proc(agent: ^Active_Inference_Agent, observation: int) -> (vfe: f64, efe: [NUM_ACTIONS]f64, action: int) {
    update_beliefs(agent, observation)
    vfe = calculate_variational_free_energy(agent, observation)
    action = 1
    for a in 1..=NUM_ACTIONS {
        efe[a - 1] = calculate_expected_free_energy(agent, a)
        if efe[a - 1] < efe[action - 1] {
            action = a
        }
    }
    agent.prior = predict_beliefs(agent, action)
    return
}

print_list :: proc(values: []f64) {
    fmt.print("[")
    for value, i in values {
        if i > 0 {
            fmt.print(", ")
        }
        fmt.printf("%.4f", value)
    }
    fmt.print("]")
}

main :: proc() {
    fmt.println("Odin Active Inference Demo")
    agent := create_agent()
    observations := [?]int{1, 2, 3, 1, 2}
    for observation, i in observations {
        vfe, efe, action := step(&agent, observation)
        fmt.printf("Cycle %d: Observation=%d, VFE=%.4f, EFE=", i + 1, observation, vfe)
        print_list(efe[:])
        fmt.printf(", Action=%d, Beliefs=", action)
        print_list(agent.beliefs[:])
        fmt.println()
    }
}
