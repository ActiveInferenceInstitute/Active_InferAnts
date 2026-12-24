// Active Inference Implementation in V
//
// Perception minimizes variational free energy and planning minimizes expected
// free energy, as defined in ../FREE_ENERGY.md.

module main

import math

struct ActiveInferenceAgent {
mut:
	beliefs []f64 = [0.25, 0.25, 0.25, 0.25]
	prior   []f64 = [0.25, 0.25, 0.25, 0.25]
	// P(o|s), one row per observation
	a_matrix [][]f64 = [
	[0.8, 0.1, 0.1, 0.3],
	[0.1, 0.8, 0.1, 0.4],
	[0.1, 0.1, 0.8, 0.3],
]
	// Per action: probability of staying, and of moving to the next state
	b_matrix [][]f64 = [
	[0.9, 0.1],
	[0.1, 0.9],
]
	// Log preferences over observations
	c_vector []f64 = [0.0, 0.5, 0.0]
}

// Exact posterior q(s) proportional to P(o|s) p(s)
fn (mut agent ActiveInferenceAgent) update_beliefs(observation int) {
	mut total := 0.0
	for s, p in agent.prior {
		agent.beliefs[s] = agent.a_matrix[observation - 1][s] * p
		total += agent.beliefs[s]
	}
	for s in 0 .. agent.beliefs.len {
		agent.beliefs[s] /= total
	}
}

// Perception: F = E_q[ln q(s) - ln p(s) - ln P(o|s)]
fn (agent ActiveInferenceAgent) calculate_variational_free_energy(observation int) f64 {
	mut vfe := 0.0
	for s, q in agent.beliefs {
		if q > 0.0 {
			vfe += q * (math.log(q) - math.log(agent.prior[s]) - math.log(agent.a_matrix[observation - 1][s]))
		}
	}
	return vfe
}

// q(s'|a)
fn (agent ActiveInferenceAgent) predict_beliefs(action int) []f64 {
	stay := agent.b_matrix[action - 1][0]
	advance := agent.b_matrix[action - 1][1]
	n := agent.beliefs.len
	mut predicted := []f64{len: n}
	for s in 0 .. n {
		predicted[s] = stay * agent.beliefs[s] + advance * agent.beliefs[(s + n - 1) % n]
	}
	return predicted
}

// Planning: G(a) = KL[q(o|a) || p(o)] + E_q(s'|a)[H[P(o|s')]]
fn (agent ActiveInferenceAgent) calculate_expected_free_energy(action int) f64 {
	predicted := agent.predict_beliefs(action)
	mut norm := 0.0
	for c in agent.c_vector {
		norm += math.exp(c)
	}
	mut risk := 0.0
	mut ambiguity := 0.0
	for o, row in agent.a_matrix {
		mut q_o := 0.0
		for s, likelihood in row {
			q_o += likelihood * predicted[s]
			ambiguity -= predicted[s] * likelihood * math.log(likelihood)
		}
		risk += q_o * (math.log(q_o) - (agent.c_vector[o] - math.log(norm)))
	}
	return risk + ambiguity
}

// One perception-action cycle: VFE, EFE per action, and the action. The predicted
// beliefs become the next prior.
fn (mut agent ActiveInferenceAgent) step(observation int) (f64, []f64, int) {
	agent.update_beliefs(observation)
	vfe := agent.calculate_variational_free_energy(observation)
	mut efe := []f64{}
	mut best := 1
	for action in 1 .. agent.b_matrix.len + 1 {
		efe << agent.calculate_expected_free_energy(action)
		if efe[action - 1] < efe[best - 1] {
			best = action
		}
	}
	agent.prior = agent.predict_beliefs(best)
	return vfe, efe, best
}

fn format_list(values []f64) string {
	mut parts := []string{}
	for value in values {
		parts << '${value:.4f}'
	}
	return '[' + parts.join(', ') + ']'
}

fn main() {
	println('V Active Inference Demo')
	mut agent := ActiveInferenceAgent{}
	for i, observation in [1, 2, 3, 1, 2] {
		vfe, efe, action := agent.step(observation)
		println('Cycle ${i + 1}: Observation=${observation}, VFE=${vfe:.4f}, EFE=${format_list(efe)}, Action=${action}, Beliefs=${format_list(agent.beliefs)}')
	}
}
