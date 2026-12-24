/**
 * Active Inference Implementation in D
 *
 * Perception minimizes variational free energy and planning minimizes expected
 * free energy, as defined in ../FREE_ENERGY.md.
 */
import std.algorithm : map, minIndex, sum;
import std.math : exp, log;
import std.stdio : writefln, writeln;

struct ActiveInferenceAgent {
    double[] beliefs = [0.25, 0.25, 0.25, 0.25];
    double[] prior = [0.25, 0.25, 0.25, 0.25];
    /// P(o|s), indexed [observation][state]
    double[][] A = [
        [0.8, 0.1, 0.1, 0.3],
        [0.1, 0.8, 0.1, 0.4],
        [0.1, 0.1, 0.8, 0.3],
    ];
    /// Per action: probability of staying, and of moving to the next state
    double[][] B = [
        [0.9, 0.1],
        [0.1, 0.9],
    ];
    /// Log preferences over observations
    double[] C = [0.0, 0.5, 0.0];

    /// Exact posterior q(s) proportional to P(o|s) p(s)
    void updateBeliefs(int observation) {
        auto joint = new double[prior.length];
        joint[] = A[observation - 1][] * prior[];
        joint[] /= joint.sum;
        beliefs = joint;
    }

    /// Perception: F = E_q[ln q(s) - ln p(s) - ln P(o|s)]
    double calculateVariationalFreeEnergy(int observation) const {
        double vfe = 0;
        foreach (s, q; beliefs)
            if (q > 0)
                vfe += q * (log(q) - log(prior[s]) - log(A[observation - 1][s]));
        return vfe;
    }

    /// q(s'|a)
    double[] predictBeliefs(int action) const {
        const double[] b = B[action - 1];
        const n = beliefs.length;
        auto predicted = new double[n];
        foreach (s, ref p; predicted)
            p = b[0] * beliefs[s] + b[1] * beliefs[(s + n - 1) % n];
        return predicted;
    }

    /// Planning: G(a) = KL[q(o|a) || p(o)] + E_q(s'|a)[H[P(o|s')]]
    double calculateExpectedFreeEnergy(int action) const {
        const predicted = predictBeliefs(action);
        const logNorm = log(C.map!(c => exp(c)).sum);
        double risk = 0, ambiguity = 0;
        foreach (o, row; A) {
            double qO = 0;
            foreach (s, likelihood; row) {
                qO += likelihood * predicted[s];
                ambiguity -= predicted[s] * likelihood * log(likelihood);
            }
            risk += qO * (log(qO) - (C[o] - logNorm));
        }
        return risk + ambiguity;
    }

    double[] expectedFreeEnergies() const {
        auto efe = new double[B.length];
        foreach (a, ref g; efe)
            g = calculateExpectedFreeEnergy(cast(int) a + 1);
        return efe;
    }
}

void main() {
    writeln("D Active Inference Demo");

    ActiveInferenceAgent agent;
    foreach (i, observation; [1, 2, 3, 1, 2]) {
        agent.updateBeliefs(observation);
        const vfe = agent.calculateVariationalFreeEnergy(observation);
        const efe = agent.expectedFreeEnergies();
        const action = cast(int) efe.minIndex + 1;
        writefln("Cycle %d: Observation=%d, VFE=%.4f, EFE=[%(%.4f, %)], Action=%d, Beliefs=[%(%.4f, %)]",
                 i + 1, observation, vfe, efe, action, agent.beliefs);
        // The predicted beliefs become the next prior.
        agent.prior = agent.predictBeliefs(action);
    }
}
