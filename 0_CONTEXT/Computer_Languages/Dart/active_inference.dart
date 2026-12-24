/// Active Inference Implementation in Dart
///
/// Perception minimizes variational free energy and planning minimizes expected
/// free energy, as defined in ../FREE_ENERGY.md.
library;

import 'dart:math';

class ActiveInferenceAgent {
  List<double> beliefs = List.filled(4, 0.25);
  List<double> prior = List.filled(4, 0.25);

  /// P(o|s), indexed [observation][state]
  final List<List<double>> a = [
    [0.8, 0.1, 0.1, 0.3],
    [0.1, 0.8, 0.1, 0.4],
    [0.1, 0.1, 0.8, 0.3],
  ];

  /// Per action: probability of staying, and of moving to the next state
  final List<List<double>> b = [
    [0.9, 0.1],
    [0.1, 0.9],
  ];

  /// Log preferences over observations
  final List<double> c = [0.0, 0.5, 0.0];

  static double _sum(Iterable<double> v) => v.fold(0.0, (x, y) => x + y);

  /// Exact posterior q(s) proportional to P(o|s) p(s)
  void updateBeliefs(int observation) {
    final joint = [
      for (int s = 0; s < prior.length; s++) a[observation - 1][s] * prior[s]
    ];
    final total = _sum(joint);
    beliefs = [for (final p in joint) p / total];
  }

  /// Perception: F = E_q[ln q(s) - ln p(s) - ln P(o|s)]
  double calculateVariationalFreeEnergy(int observation) {
    double vfe = 0;
    for (int s = 0; s < beliefs.length; s++) {
      final q = beliefs[s];
      if (q > 0) {
        vfe += q * (log(q) - log(prior[s]) - log(a[observation - 1][s]));
      }
    }
    return vfe;
  }

  /// q(s'|a)
  List<double> predictBeliefs(int action) {
    final [stay, advance] = b[action - 1];
    final n = beliefs.length;
    return [
      for (int s = 0; s < n; s++)
        stay * beliefs[s] + advance * beliefs[(s + n - 1) % n]
    ];
  }

  /// Planning: G(a) = KL[q(o|a) || p(o)] + E_q(s'|a)[H[P(o|s')]]
  double calculateExpectedFreeEnergy(int action) {
    final predicted = predictBeliefs(action);
    final logNorm = log(_sum(c.map(exp)));
    double risk = 0, ambiguity = 0;
    for (int o = 0; o < a.length; o++) {
      double qO = 0;
      for (int s = 0; s < predicted.length; s++) {
        final likelihood = a[o][s];
        qO += likelihood * predicted[s];
        ambiguity -= predicted[s] * likelihood * log(likelihood);
      }
      risk += qO * (log(qO) - (c[o] - logNorm));
    }
    return risk + ambiguity;
  }

  /// One perception-action cycle; the predicted beliefs become the next prior.
  ({double vfe, List<double> efe, int action}) step(int observation) {
    updateBeliefs(observation);
    final vfe = calculateVariationalFreeEnergy(observation);
    final efe = [
      for (int action = 1; action <= b.length; action++)
        calculateExpectedFreeEnergy(action)
    ];
    final action = efe.indexOf(efe.reduce(min)) + 1;
    prior = predictBeliefs(action);
    return (vfe: vfe, efe: efe, action: action);
  }
}

String formatList(List<double> values) =>
    '[${values.map((v) => v.toStringAsFixed(4)).join(', ')}]';

void main() {
  print('Dart Active Inference Demo');

  final agent = ActiveInferenceAgent();
  const observations = [1, 2, 3, 1, 2];
  for (int i = 0; i < observations.length; i++) {
    final r = agent.step(observations[i]);
    print('Cycle ${i + 1}: Observation=${observations[i]}, '
        'VFE=${r.vfe.toStringAsFixed(4)}, EFE=${formatList(r.efe)}, '
        'Action=${r.action}, Beliefs=${formatList(agent.beliefs)}');
  }
}
