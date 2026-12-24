package main

import (
	"fmt"
	"log"
	"math"
	"strings"
)

// GenerativeModel holds a discrete generative model.
type GenerativeModel struct {
	A [][]float64   // P(o|s), indexed [observation][state]
	B [][][]float64 // P(s'|s,a), indexed [action][state][next state]
	C []float64     // log preferences over observations, up to a constant
	D []float64     // prior over the first state
}

// DiscreteAgent perceives by minimizing variational free energy and plans by
// minimizing expected free energy, as defined in ../FREE_ENERGY.md.
type DiscreteAgent struct {
	model   GenerativeModel
	Beliefs []float64
	prior   []float64
}

// NewDiscreteAgent starts an agent from the prior of its model.
func NewDiscreteAgent(model GenerativeModel) *DiscreteAgent {
	return &DiscreteAgent{model: model, Beliefs: model.D, prior: model.D}
}

// UpdateBeliefs sets the exact posterior q(s) proportional to P(o|s) p(s).
func (a *DiscreteAgent) UpdateBeliefs(observation int) error {
	joint := make([]float64, len(a.prior))
	var evidence float64
	for s, p := range a.prior {
		joint[s] = a.model.A[observation][s] * p
		evidence += joint[s]
	}
	if evidence <= 0 {
		return fmt.Errorf("the model gives observation %d no probability", observation)
	}
	for s := range joint {
		joint[s] /= evidence
	}
	a.Beliefs = joint
	return nil
}

// VariationalFreeEnergy is F = E_q[ln q(s) - ln p(s) - ln P(o|s)] for the
// observation that the beliefs were updated on.
func (a *DiscreteAgent) VariationalFreeEnergy(observation int) float64 {
	var vfe float64
	for s, q := range a.Beliefs {
		if q > 0 {
			vfe += q * (math.Log(q) - math.Log(a.prior[s]) - math.Log(a.model.A[observation][s]))
		}
	}
	return vfe
}

// PredictBeliefs returns q(s'|a).
func (a *DiscreteAgent) PredictBeliefs(action int) []float64 {
	predicted := make([]float64, len(a.Beliefs))
	for s, q := range a.Beliefs {
		for next, p := range a.model.B[action][s] {
			predicted[next] += q * p
		}
	}
	return predicted
}

// ExpectedFreeEnergy is G(a) = KL[q(o|a) || p(o)] + E_q(s'|a)[H[P(o|s')]].
func (a *DiscreteAgent) ExpectedFreeEnergy(action int) float64 {
	predicted := a.PredictBeliefs(action)
	var norm, risk, ambiguity float64
	for _, c := range a.model.C {
		norm += math.Exp(c)
	}
	for o, row := range a.model.A {
		var qo float64
		for s, likelihood := range row {
			qo += likelihood * predicted[s]
			if likelihood > 0 {
				ambiguity -= predicted[s] * likelihood * math.Log(likelihood)
			}
		}
		if qo > 0 {
			risk += qo * (math.Log(qo) - (a.model.C[o] - math.Log(norm)))
		}
	}
	return risk + ambiguity
}

// Step runs one perception-action cycle. The predicted beliefs become the next prior.
func (a *DiscreteAgent) Step(observation int) (vfe float64, efe []float64, action int, err error) {
	if err = a.UpdateBeliefs(observation); err != nil {
		return
	}
	vfe = a.VariationalFreeEnergy(observation)
	for candidate := range a.model.B {
		efe = append(efe, a.ExpectedFreeEnergy(candidate))
		if efe[candidate] < efe[action] {
			action = candidate
		}
	}
	a.prior = a.PredictBeliefs(action)
	return
}

func formatList(values []float64) string {
	parts := make([]string, len(values))
	for i, v := range values {
		parts[i] = fmt.Sprintf("%.4f", v)
	}
	return "[" + strings.Join(parts, ", ") + "]"
}

// referenceModel is the model of ../FREE_ENERGY.md: the first action mostly stays in
// a state and the second mostly moves to the next one.
func referenceModel() GenerativeModel {
	transition := func(stay float64) [][]float64 {
		rows := make([][]float64, 4)
		for s := range rows {
			rows[s] = make([]float64, 4)
			rows[s][s] = stay
			rows[s][(s+1)%4] = 1 - stay
		}
		return rows
	}
	return GenerativeModel{
		A: [][]float64{
			{0.8, 0.1, 0.1, 0.3},
			{0.1, 0.8, 0.1, 0.4},
			{0.1, 0.1, 0.8, 0.3},
		},
		B: [][][]float64{transition(0.9), transition(0.1)},
		C: []float64{0, 0.5, 0},
		D: []float64{0.25, 0.25, 0.25, 0.25},
	}
}

func main() {
	agent := NewDiscreteAgent(referenceModel())
	for i, observation := range []int{1, 2, 3, 1, 2} {
		vfe, efe, action, err := agent.Step(observation - 1)
		if err != nil {
			log.Fatal(err)
		}
		fmt.Printf("Cycle %d: Observation=%d, VFE=%.4f, EFE=%s, Action=%d, Beliefs=%s\n",
			i+1, observation, vfe, formatList(efe), action+1, formatList(agent.Beliefs))
	}
}
