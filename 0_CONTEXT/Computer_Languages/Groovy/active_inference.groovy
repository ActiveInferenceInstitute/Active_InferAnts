/**
 * Active Inference Implementation in Groovy
 *
 * Perception minimizes variational free energy and planning minimizes expected
 * free energy, as defined in ../FREE_ENERGY.md.
 */

class ActiveInferenceAgent {
    List<Double> beliefs = [0.25d, 0.25d, 0.25d, 0.25d]
    List<Double> prior = [0.25d, 0.25d, 0.25d, 0.25d]
    /** P(o|s), one row per observation */
    List<List<Double>> A = [
        [0.8d, 0.1d, 0.1d, 0.3d],
        [0.1d, 0.8d, 0.1d, 0.4d],
        [0.1d, 0.1d, 0.8d, 0.3d]
    ]
    /** Per action: probability of staying, and of moving to the next state */
    List<List<Double>> B = [
        [0.9d, 0.1d],
        [0.1d, 0.9d]
    ]
    /** Log preferences over observations */
    List<Double> C = [0.0d, 0.5d, 0.0d]

    /** Exact posterior q(s) proportional to P(o|s) p(s) */
    void updateBeliefs(int observation) {
        def joint = [A[observation - 1], prior].transpose().collect { l, p -> l * p }
        double total = joint.sum()
        beliefs = joint.collect { it / total }
    }

    /** Perception: F = E_q[ln q(s) - ln p(s) - ln P(o|s)] */
    double calculateVariationalFreeEnergy(int observation) {
        double vfe = 0
        [beliefs, prior, A[observation - 1]].transpose().each { q, p, l ->
            if (q > 0) vfe += q * (Math.log(q) - Math.log(p) - Math.log(l))
        }
        return vfe
    }

    /** q(s'|a) */
    List<Double> predictBeliefs(int action) {
        def (stay, advance) = B[action - 1]
        // Index -1 wraps round to the last state.
        return (0..<beliefs.size()).collect { stay * beliefs[it] + advance * beliefs[it - 1] }
    }

    /** Planning: G(a) = KL[q(o|a) || p(o)] + E_q(s'|a)[H[P(o|s')]] */
    double calculateExpectedFreeEnergy(int action) {
        def predicted = predictBeliefs(action)
        double logNorm = Math.log(C.collect { Math.exp(it) }.sum() as double)
        double risk = 0, ambiguity = 0
        A.eachWithIndex { row, o ->
            double qO = 0
            row.eachWithIndex { double l, int s ->
                qO += l * predicted[s]
                ambiguity -= predicted[s] * l * Math.log(l)
            }
            risk += qO * (Math.log(qO) - (C[o] - logNorm))
        }
        return risk + ambiguity
    }

    /** One perception-action cycle; the predicted beliefs become the next prior. */
    Map step(int observation) {
        updateBeliefs(observation)
        double vfe = calculateVariationalFreeEnergy(observation)
        def efe = (1..B.size()).collect { calculateExpectedFreeEnergy(it) }
        int action = efe.indexOf(efe.min()) + 1
        prior = predictBeliefs(action)
        return [vfe: vfe, efe: efe, action: action]
    }
}

String formatList(List<Double> values) {
    '[' + values.collect { String.format('%.4f', it) }.join(', ') + ']'
}

// Main
println 'Groovy Active Inference Demo'

def agent = new ActiveInferenceAgent()
[1, 2, 3, 1, 2].eachWithIndex { observation, i ->
    def r = agent.step(observation)
    printf('Cycle %d: Observation=%d, VFE=%.4f, EFE=%s, Action=%d, Beliefs=%s%n',
           i + 1, observation, r.vfe, formatList(r.efe), r.action, formatList(agent.beliefs))
}
