using System.Text.Json;

namespace ActiveInference;

/// <summary>
/// Configuration for Active Inference Agent
/// </summary>
public record AgentConfig
{
    public int NStates { get; init; } = 3;
    public int NObservations { get; init; } = 3;
    public int NActions { get; init; } = 3;
    public string OutputDirectory { get; init; } = "output";

    public void Validate()
    {
        if (NStates <= 0) throw new ArgumentException("Number of states must be positive");
        if (NObservations <= 0) throw new ArgumentException("Number of observations must be positive");
        if (NActions <= 0) throw new ArgumentException("Number of actions must be positive");
    }
}

/// <summary>
/// Generative model of a discrete agent
/// </summary>
/// <param name="A">P(o|s), indexed [observation, state]</param>
/// <param name="B">P(s'|s,a), indexed [action][state, next state]</param>
/// <param name="C">Log preferences over observations, up to a constant</param>
/// <param name="D">Prior over the first state</param>
public record GenerativeModel(double[,] A, double[][,] B, double[] C, double[] D);

/// <summary>
/// Expected free energy of an action: Expected = -(Pragmatic + Epistemic)
/// </summary>
public record ExpectedFreeEnergy(double Expected, double Pragmatic, double Epistemic);

/// <summary>
/// Agent statistics for analysis
/// </summary>
public record AgentStatistics(
    int TotalSteps, double AverageFreeEnergy, double[] ActionDistribution, double[] FinalBeliefs);

/// <summary>
/// Custom exception for Active Inference operations
/// </summary>
public class ActiveInferenceException(string message) : Exception(message);

/// <summary>
/// Active Inference Agent. Perception minimizes variational free energy and planning
/// minimizes expected free energy, as defined in ../FREE_ENERGY.md.
/// </summary>
public class ActiveInferenceAgent
{
    private static readonly JsonSerializerOptions Indented = new() { WriteIndented = true };

    private readonly AgentConfig _config;
    private readonly GenerativeModel _model;

    private double[] _beliefs;
    private double[] _prior;      // prior used by the latest belief update
    private double[] _nextPrior;  // prior for the next belief update
    private int? _lastObservation;

    private readonly List<double[]> _beliefHistory = [];
    private readonly List<int> _actionHistory = [];
    private readonly List<int> _observationHistory = [];
    private readonly List<double> _freeEnergyHistory = [];

    public ActiveInferenceAgent(AgentConfig config, GenerativeModel? model = null)
    {
        config.Validate();
        _config = config;
        _model = model ?? DefaultModel(config);
        _beliefs = _prior = _nextPrior = _model.D;
    }

    public double[] Beliefs => (double[])_beliefs.Clone();

    /// <summary>
    /// A noisy diagonal likelihood, and actions that move left, move right or explore
    /// </summary>
    private static GenerativeModel DefaultModel(AgentConfig config)
    {
        var random = new Random(42); // For reproducible results
        int states = config.NStates, observations = config.NObservations;

        var a = new double[observations, states];
        for (int s = 0; s < states; s++)
        {
            var column = new double[observations];
            for (int o = 0; o < observations; o++)
                column[o] = (o == s % observations ? 0.7 : 0.1) + (random.NextDouble() - 0.5) * 0.1;
            for (int o = 0; o < observations; o++)
                a[o, s] = column[o] / column.Sum();
        }

        var b = new double[config.NActions][,];
        for (int action = 0; action < config.NActions; action++)
        {
            b[action] = new double[states, states];
            for (int s = 0; s < states; s++)
            {
                var row = Enumerable.Repeat(0.1, states).ToArray();
                if (action == 0) row[Math.Max(0, s - 1)] = 0.6;
                else if (action == 1) row[Math.Min(states - 1, s + 1)] = 0.6;
                for (int next = 0; next < states; next++)
                    b[action][s, next] = row[next] / row.Sum();
            }
        }

        // Prefer the first observation, such as food
        var c = new double[observations];
        c[0] = 1.0;
        return new GenerativeModel(a, b, c, Enumerable.Repeat(1.0 / states, states).ToArray());
    }

    /// <summary>
    /// Update beliefs to the exact posterior: q(s) = P(s|o) ∝ P(o|s) p(s)
    /// </summary>
    public double[] UpdateBeliefs(int observation)
    {
        if (observation < 0 || observation >= _config.NObservations)
            throw new ActiveInferenceException($"Invalid observation index: {observation}");

        var joint = _nextPrior.Select((p, s) => _model.A[observation, s] * p).ToArray();
        var evidence = joint.Sum();
        if (evidence <= 0.0)
            throw new ActiveInferenceException("The model gives this observation no probability");

        _prior = _nextPrior;
        _beliefs = joint.Select(p => p / evidence).ToArray();
        // Unless an action is taken, the next observation is about the same state.
        _nextPrior = _beliefs;
        _lastObservation = observation;
        _beliefHistory.Add(_beliefs);
        return Beliefs;
    }

    /// <summary>
    /// Perception: F = E_q[ln q(s) - ln p(s) - ln P(o|s)] for the latest observation
    /// </summary>
    public double CalculateVariationalFreeEnergy()
    {
        if (_lastObservation is not int observation)
            throw new ActiveInferenceException("Variational free energy needs an observation");

        return _beliefs
            .Select((q, s) => q > 0.0
                ? q * (Math.Log(q) - Math.Log(_prior[s]) - Math.Log(_model.A[observation, s]))
                : 0.0)
            .Sum();
    }

    /// <summary>
    /// Predict beliefs after an action: q(s'|a)
    /// </summary>
    public double[] PredictBeliefs(int action)
    {
        if (action < 0 || action >= _config.NActions)
            throw new ActiveInferenceException($"Invalid action index: {action}");

        return Enumerable.Range(0, _config.NStates)
            .Select(next => _beliefs.Select((q, s) => q * _model.B[action][s, next]).Sum())
            .ToArray();
    }

    /// <summary>
    /// Planning: G(a) = KL[q(o|a) || p(o)] + E_q(s'|a)[H[P(o|s')]]
    ///                = -(pragmatic value + epistemic value)
    /// </summary>
    public ExpectedFreeEnergy CalculateExpectedFreeEnergy(int action)
    {
        var predicted = PredictBeliefs(action);
        var observed = Enumerable.Range(0, _config.NObservations)
            .Select(o => predicted.Select((q, s) => _model.A[o, s] * q).Sum())
            .ToArray();

        // Expected log preference, E_q(o|a)[ln p(o)]
        var logNorm = Math.Log(_model.C.Sum(Math.Exp));
        var pragmatic = observed.Select((q, o) => q * (_model.C[o] - logNorm)).Sum();

        // Expected information gain about the state, H[q(o|a)] - E_q(s'|a)[H[P(o|s')]]
        var ambiguity = predicted
            .Select((q, s) => q * Entropy(
                Enumerable.Range(0, _config.NObservations).Select(o => _model.A[o, s])))
            .Sum();
        var epistemic = Entropy(observed) - ambiguity;

        return new ExpectedFreeEnergy(-(pragmatic + epistemic), pragmatic, epistemic);
    }

    private static double Entropy(IEnumerable<double> probabilities) =>
        -probabilities.Where(p => p > 0.0).Sum(p => p * Math.Log(p));

    /// <summary>
    /// Select the action with the least expected free energy
    /// </summary>
    public int SelectAction() =>
        Enumerable.Range(0, _config.NActions).MinBy(a => CalculateExpectedFreeEnergy(a).Expected);

    /// <summary>
    /// Execute one perception-action cycle; the predicted beliefs become the next prior
    /// </summary>
    public int Step(int observation)
    {
        UpdateBeliefs(observation);
        _freeEnergyHistory.Add(CalculateVariationalFreeEnergy());

        var action = SelectAction();
        _nextPrior = PredictBeliefs(action);
        _actionHistory.Add(action);
        _observationHistory.Add(observation);
        return action;
    }

    /// <summary>
    /// Get agent statistics
    /// </summary>
    public AgentStatistics GetStatistics()
    {
        var steps = _actionHistory.Count;
        return new AgentStatistics(
            steps,
            steps > 0 ? _freeEnergyHistory.Average() : 0.0,
            Enumerable.Range(0, _config.NActions)
                .Select(a => steps > 0 ? (double)_actionHistory.Count(x => x == a) / steps : 0.0)
                .ToArray(),
            Beliefs);
    }

    /// <summary>
    /// Save results to output directory
    /// </summary>
    public void SaveResults()
    {
        Directory.CreateDirectory(_config.OutputDirectory);
        string At(string name) => Path.Combine(_config.OutputDirectory, name);

        File.WriteAllText(At("config.json"), JsonSerializer.Serialize(_config, Indented));
        File.WriteAllText(At("statistics.json"), JsonSerializer.Serialize(GetStatistics(), Indented));
        File.WriteAllLines(At("belief_history.csv"),
            _beliefHistory
                .Select((q, i) => $"{i},{string.Join(",", q.Select(p => p.ToString("F4")))}")
                .Prepend("Step," + string.Join(",", Enumerable.Range(0, _config.NStates).Select(s => $"State{s}"))));
        File.WriteAllLines(At("action_history.csv"),
            _actionHistory
                .Select((action, i) => $"{i},{action},{_observationHistory[i]},{_freeEnergyHistory[i]:F4}")
                .Prepend("Step,Action,Observation,VariationalFreeEnergy"));
    }
}

/// <summary>
/// Main program entry point
/// </summary>
internal static class Program
{
    private static void Main() => Demo.Run();
}
