#!/usr/bin/env python3
"""Reference values for the free energies the language ports compute.

See FREE_ENERGY.md for the definitions. Standard library only, so that any port
can be checked against it: every port prints the same five lines as this script.
"""

from math import exp, log

# P(o|s), indexed [observation][state]. State 4 is the ambiguous one.
A = [
    [0.8, 0.1, 0.1, 0.3],
    [0.1, 0.8, 0.1, 0.4],
    [0.1, 0.1, 0.8, 0.3],
]
# Per action, the probability of staying in a state; otherwise the next state
# follows (state 4 is followed by state 1). Action 1 stays, action 2 advances.
STAY = [0.9, 0.1]
# Log preferences over observations, up to a constant: ln p(o) = ln softmax(C).
C = [0.0, 0.5, 0.0]
# Prior over the first state.
D = [0.25, 0.25, 0.25, 0.25]
OBSERVATIONS = [1, 2, 3, 1, 2]


def update_beliefs(prior, observation):
    """Return the exact posterior q(s) = P(s|o) for a 1-based observation."""
    joint = [likelihood * p for likelihood, p in zip(A[observation - 1], prior)]
    evidence = sum(joint)
    return [p / evidence for p in joint]


def variational_free_energy(beliefs, prior, observation):
    """Perception: F = E_q[ln q(s) - ln p(s) - ln P(o|s)] for the observation seen."""
    return sum(
        q * (log(q) - log(p) - log(likelihood))
        for q, p, likelihood in zip(beliefs, prior, A[observation - 1])
        if q > 0
    )


def predict_beliefs(beliefs, action):
    """Return q(s'|a) for a 1-based action."""
    stay = STAY[action - 1]
    return [stay * q + (1 - stay) * beliefs[s - 1] for s, q in enumerate(beliefs)]


def expected_free_energy(beliefs, action):
    """Planning: G(a) = KL[q(o|a) || p(o)] + E_q(s'|a)[H[P(o|s')]]."""
    predicted = predict_beliefs(beliefs, action)
    log_norm = log(sum(exp(c) for c in C))
    risk = 0.0
    for row, c in zip(A, C):
        q_o = sum(likelihood * q for likelihood, q in zip(row, predicted))
        risk += q_o * (log(q_o) - (c - log_norm))
    ambiguity = -sum(
        q * row[s] * log(row[s]) for s, q in enumerate(predicted) for row in A
    )
    return risk + ambiguity


def run(observations=OBSERVATIONS):
    """Yield (observation, vfe, efe per action, action, beliefs) for each cycle."""
    prior = list(D)
    for observation in observations:
        beliefs = update_beliefs(prior, observation)
        vfe = variational_free_energy(beliefs, prior, observation)
        efe = [expected_free_energy(beliefs, a) for a in range(1, len(STAY) + 1)]
        action = efe.index(min(efe)) + 1
        yield observation, vfe, efe, action, beliefs
        prior = predict_beliefs(beliefs, action)


def main():
    for cycle, (observation, vfe, efe, action, beliefs) in enumerate(run(), 1):
        print(
            f"Cycle {cycle}: Observation={observation}, VFE={vfe:.4f}, "
            f"EFE=[{', '.join(f'{g:.4f}' for g in efe)}], Action={action}, "
            f"Beliefs=[{', '.join(f'{q:.4f}' for q in beliefs)}]"
        )


if __name__ == "__main__":
    main()
