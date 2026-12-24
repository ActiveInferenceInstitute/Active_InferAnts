# Active Inference Implementation in Nim
#
# Perception minimizes variational free energy and planning minimizes expected
# free energy, as defined in ../FREE_ENERGY.md.

import math, sequtils, strformat, strutils

type
  ActiveInferenceAgent = object
    beliefs: seq[float]
    prior: seq[float]
    aMatrix: seq[seq[float]] # P(o|s), indexed [observation][state]
    bMatrix: seq[seq[float]] # per action: probability of staying, of advancing
    cVector: seq[float]      # log preferences over observations

proc newActiveInferenceAgent(): ActiveInferenceAgent =
  result.beliefs = @[0.25, 0.25, 0.25, 0.25]
  result.prior = result.beliefs
  result.aMatrix = @[
    @[0.8, 0.1, 0.1, 0.3],
    @[0.1, 0.8, 0.1, 0.4],
    @[0.1, 0.1, 0.8, 0.3]
  ]
  result.bMatrix = @[
    @[0.9, 0.1],
    @[0.1, 0.9]
  ]
  result.cVector = @[0.0, 0.5, 0.0]

proc updateBeliefs(agent: var ActiveInferenceAgent, observation: int) =
  ## Exact posterior q(s) proportional to P(o|s) p(s)
  let joint = zip(agent.aMatrix[observation - 1], agent.prior).mapIt(it[0] * it[1])
  let total = sum(joint)
  agent.beliefs = joint.mapIt(it / total)

proc calculateVariationalFreeEnergy(agent: ActiveInferenceAgent, observation: int): float =
  ## Perception: F = E_q[ln q(s) - ln p(s) - ln P(o|s)]
  for s, q in agent.beliefs:
    if q > 0.0:
      result += q * (ln(q) - ln(agent.prior[s]) - ln(agent.aMatrix[observation - 1][s]))

proc predictBeliefs(agent: ActiveInferenceAgent, action: int): seq[float] =
  ## q(s'|a)
  let b = agent.bMatrix[action - 1]
  let n = agent.beliefs.len
  for s in 0 ..< n:
    result.add(b[0] * agent.beliefs[s] + b[1] * agent.beliefs[(s + n - 1) mod n])

proc calculateExpectedFreeEnergy(agent: ActiveInferenceAgent, action: int): float =
  ## Planning: G(a) = KL[q(o|a) || p(o)] + E_q(s'|a)[H[P(o|s')]]
  let predicted = agent.predictBeliefs(action)
  let logNorm = ln(sum(agent.cVector.mapIt(exp(it))))
  for o, row in agent.aMatrix:
    var qO = 0.0
    for s, likelihood in row:
      qO += likelihood * predicted[s]
      result -= predicted[s] * likelihood * ln(likelihood)
    result += qO * (ln(qO) - (agent.cVector[o] - logNorm))

proc step(agent: var ActiveInferenceAgent, observation: int): (float, seq[float], int) =
  ## One perception-action cycle; the predicted beliefs become the next prior.
  agent.updateBeliefs(observation)
  let vfe = agent.calculateVariationalFreeEnergy(observation)
  var efe: seq[float]
  for action in 1 .. agent.bMatrix.len:
    efe.add(agent.calculateExpectedFreeEnergy(action))
  let action = minIndex(efe) + 1
  agent.prior = agent.predictBeliefs(action)
  (vfe, efe, action)

proc formatList(values: seq[float]): string =
  "[" & values.mapIt(formatFloat(it, ffDecimal, 4)).join(", ") & "]"

# Demo
var agent = newActiveInferenceAgent()
echo "Nim Active Inference Demo"

for i, observation in [1, 2, 3, 1, 2]:
  let (vfe, efe, action) = agent.step(observation)
  echo &"Cycle {i + 1}: Observation={observation}, VFE={vfe:.4f}, ",
    &"EFE={formatList(efe)}, Action={action}, Beliefs={formatList(agent.beliefs)}"
