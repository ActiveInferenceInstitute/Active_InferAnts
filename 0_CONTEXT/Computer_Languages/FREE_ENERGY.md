# Free energy in the language ports

The ports use two free energies, one for each half of the perception-action loop:

- **Perception** minimizes the **variational free energy** of the beliefs, given the
  observation the agent has received.
- **Planning** minimizes the **expected free energy** of each action, averaged over the
  observations the agent predicts for it.

The Institute set this definition for all ports in
[issue #92](https://github.com/ActiveInferenceInstitute/Active_InferAnts/issues/92).
Logarithms are natural, so both quantities are in nats.

## The model

| Symbol | Meaning |
|--------|---------|
| A | Likelihood `P(o\|s)`. For each state, the probabilities of the observations sum to 1. |
| B | Transitions `P(s'\|s,a)`. For each state and action, the probabilities of the next states sum to 1. |
| C | Log preferences over observations, up to a constant: `ln p(o) = C_o - ln Σ exp(C)`. A higher value is preferred. |
| D | Prior over the first state. |

## Perception: variational free energy

```
F = E_q[ln q(s) - ln p(s) - ln P(o|s)]
  = KL[q(s) || p(s)] - E_q[ln P(o|s)]        complexity - accuracy
```

- `o` is the observation received, not an average over observations.
- `p(s)` is the prior that the beliefs were updated from: D for the first observation,
  then the beliefs predicted for the chosen action.
- The ports compute the exact posterior, `q(s) ∝ P(o|s) p(s)`. For it, F has its lowest
  value, the surprise `-ln P(o)`.

## Planning: expected free energy

```
G(a) = KL[q(o|a) || p(o)] + E_q(s'|a)[H[P(o|s')]]        risk + ambiguity
```

with `q(s'|a) = Σ_s P(s'|s,a) q(s)` and `q(o|a) = Σ_s' P(o|s') q(s'|a)`. The same quantity
in its other common form is

```
G(a) = -(E_q(o|a)[ln p(o)] + H[q(o|a)] - E_q(s'|a)[H[P(o|s')]])
     = -(pragmatic value + epistemic value)
```

The agent chooses the action with the lowest G. The entropy of the beliefs is not an
expected free energy: it is the same for every action.

## The reference check

[`free_energy_reference.py`](free_energy_reference.py) computes both quantities for a
small model with four states, three observations and two actions. The first action mostly
stays in a state and the second mostly moves to the next one. The agent then receives the
observations 1, 2, 3, 1, 2:

```
Cycle 1: Observation=1, VFE=1.1239, EFE=[0.9033, 0.7093], Action=2, Beliefs=[0.6154, 0.0769, 0.0769, 0.2308]
Cycle 2: Observation=2, VFE=0.6524, EFE=[0.7634, 0.9542], Action=1, Beliefs=[0.0517, 0.8626, 0.0148, 0.0709]
Cycle 3: Observation=3, VFE=1.6997, EFE=[0.7739, 0.9279], Action=1, Beliefs=[0.0293, 0.4277, 0.4358, 0.1072]
Cycle 4: Observation=1, VFE=1.8708, EFE=[0.7841, 0.7999], Action=1, Beliefs=[0.1929, 0.2518, 0.2825, 0.2728]
Cycle 5: Observation=2, VFE=1.0376, EFE=[0.7843, 0.8338], Action=1, Beliefs=[0.0567, 0.5553, 0.0789, 0.3091]
```

Every port prints these five lines, computed by its own code. The tests in
[`tests/test_free_energy_reference.py`](../../tests/test_free_energy_reference.py) run each
port whose tools are installed and compare the numbers. The status column of the
[language table](README.md#language-implementations) says which ports have been checked.
