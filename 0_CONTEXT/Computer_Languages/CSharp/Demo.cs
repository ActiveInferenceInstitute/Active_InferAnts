namespace ActiveInference;

public record Position(int X, int Y);

public record EnvironmentConfig
{
    public int GridSize { get; init; } = 8;
    public int NAnts { get; init; } = 5;
    public int FoodSources { get; init; } = 3;
    public double PheromoneDecay { get; init; } = 0.95;
    public int MaxSteps { get; init; } = 50;

    public void Validate()
    {
        if (GridSize <= 0 || NAnts <= 0 || FoodSources < 0)
            throw new ArgumentException("Invalid environment configuration");
    }
}

/// <summary>
/// Ant Colony Environment for multi-agent simulation
/// </summary>
public class AntColonyEnvironment
{
    private sealed class Ant(int id, Position position, ActiveInferenceAgent agent)
    {
        public int Id { get; } = id;
        public Position Position { get; set; } = position;
        public ActiveInferenceAgent Agent { get; } = agent;
        public bool CarryingFood { get; set; }
        public double Energy { get; set; } = 100.0;
    }

    private readonly EnvironmentConfig _config;
    private readonly double[,] _homePheromone;
    private readonly double[,] _foodPheromone;
    private readonly double[,] _food;
    private readonly Ant[] _ants;
    private readonly Random _random = new(42);

    public AntColonyEnvironment(EnvironmentConfig config)
    {
        config.Validate();
        _config = config;
        _homePheromone = new double[config.GridSize, config.GridSize];
        _foodPheromone = new double[config.GridSize, config.GridSize];
        _food = new double[config.GridSize, config.GridSize];

        for (int i = 0; i < config.FoodSources; i++)
        {
            var (x, y) = RandomPosition();
            _food[y, x] = 10.0;
        }

        var agentConfig = new AgentConfig { NStates = 4, NObservations = 3, NActions = 4 };
        _ants = Enumerable.Range(0, config.NAnts)
            .Select(id => new Ant(id, RandomPosition(), new ActiveInferenceAgent(agentConfig)))
            .ToArray();
    }

    private Position RandomPosition() =>
        new(_random.Next(_config.GridSize), _random.Next(_config.GridSize));

    private int GenerateObservation(Position position)
    {
        double food = 0.0, home = 0.0, trail = 0.0;
        for (int y = Math.Max(0, position.Y - 1); y <= Math.Min(_config.GridSize - 1, position.Y + 1); y++)
        {
            for (int x = Math.Max(0, position.X - 1); x <= Math.Min(_config.GridSize - 1, position.X + 1); x++)
            {
                food = Math.Max(food, _food[y, x]);
                home = Math.Max(home, _homePheromone[y, x]);
                trail = Math.Max(trail, _foodPheromone[y, x]);
            }
        }

        if (food > 0.0) return 0;  // Food present
        if (trail > 0.5) return 1; // Strong food pheromone
        return 2;                  // Home pheromone, or nothing
    }

    private Position ExecuteAction(Position position, int action)
    {
        int last = _config.GridSize - 1;
        return action switch
        {
            0 => position with { Y = Math.Max(0, position.Y - 1) },    // North
            1 => position with { X = Math.Min(last, position.X + 1) }, // East
            2 => position with { Y = Math.Min(last, position.Y + 1) }, // South
            _ => position with { X = Math.Max(0, position.X - 1) }     // West
        };
    }

    private void Update()
    {
        for (int y = 0; y < _config.GridSize; y++)
        {
            for (int x = 0; x < _config.GridSize; x++)
            {
                _homePheromone[y, x] *= _config.PheromoneDecay;
                _foodPheromone[y, x] *= _config.PheromoneDecay;
            }
        }

        foreach (var ant in _ants)
        {
            var action = ant.Agent.Step(GenerateObservation(ant.Position));
            ant.Position = ExecuteAction(ant.Position, action);

            var (x, y) = ant.Position;
            var pheromone = ant.CarryingFood ? _foodPheromone : _homePheromone;
            pheromone[y, x] = Math.Min(1.0, pheromone[y, x] + 0.1);

            if (_food[y, x] > 0.0)
            {
                ant.CarryingFood = true;
                _food[y, x]--;
                ant.Energy = Math.Min(100.0, ant.Energy + 20.0);
            }
            ant.Energy = Math.Max(0.0, ant.Energy - 1.0);
        }
    }

    private double TotalPheromones() =>
        _homePheromone.Cast<double>().Sum() + _foodPheromone.Cast<double>().Sum();

    public void RunSimulation()
    {
        for (int step = 1; step <= _config.MaxSteps; step++)
        {
            Update();
            if (step % 10 == 0)
            {
                Console.WriteLine($"Step {step}: Pheromones={TotalPheromones():F2}, " +
                    $"Food={_ants.Count(ant => ant.CarryingFood)}");
            }
        }
        foreach (var ant in _ants)
        {
            Console.WriteLine($"  Ant {ant.Id}: Energy={ant.Energy:F1}, Food={ant.CarryingFood}, " +
                $"Average free energy={ant.Agent.GetStatistics().AverageFreeEnergy:F3}");
        }
    }
}

/// <summary>
/// Demonstrations
/// </summary>
public static class Demo
{
    private static string List(IEnumerable<double> values, string format = "F3") =>
        $"[{string.Join(", ", values.Select(v => v.ToString(format)))}]";

    /// <summary>
    /// Run the agent on the model of ../FREE_ENERGY.md. Observations and actions are
    /// printed counting from 1.
    /// </summary>
    public static void RunReferenceCheck()
    {
        static double[,] Transition(double stay)
        {
            var b = new double[4, 4];
            for (int s = 0; s < 4; s++)
            {
                b[s, s] = stay;
                b[s, (s + 1) % 4] = 1 - stay;
            }
            return b;
        }

        var agent = new ActiveInferenceAgent(
            new AgentConfig { NStates = 4, NObservations = 3, NActions = 2 },
            new GenerativeModel(
                new[,] { { 0.8, 0.1, 0.1, 0.3 }, { 0.1, 0.8, 0.1, 0.4 }, { 0.1, 0.1, 0.8, 0.3 } },
                [Transition(0.9), Transition(0.1)],
                [0.0, 0.5, 0.0],
                [0.25, 0.25, 0.25, 0.25]));

        Console.WriteLine("Reference check (see FREE_ENERGY.md):");
        int[] observations = [1, 2, 3, 1, 2];
        for (int i = 0; i < observations.Length; i++)
        {
            var action = agent.Step(observations[i] - 1);
            var efe = new[] { 0, 1 }.Select(a => agent.CalculateExpectedFreeEnergy(a).Expected);
            Console.WriteLine($"Cycle {i + 1}: Observation={observations[i]}, " +
                $"VFE={agent.CalculateVariationalFreeEnergy():F4}, EFE={List(efe, "F4")}, " +
                $"Action={action + 1}, Beliefs={List(agent.Beliefs, "F4")}");
        }
    }

    public static void RunSingleAgentDemo()
    {
        Console.WriteLine("\n🧠 Single Agent C# Demo");
        Console.WriteLine("======================");

        var config = new AgentConfig { OutputDirectory = "output/single_agent" };
        var agent = new ActiveInferenceAgent(config);
        var random = new Random(42);
        Console.WriteLine($"Initial beliefs: {List(agent.Beliefs)}");

        for (int t = 1; t <= 10; t++)
        {
            var observation = random.Next(config.NObservations);
            var action = agent.Step(observation);
            Console.WriteLine($"Step {t}: Observation={observation}, Action={action}, " +
                $"Beliefs={List(agent.Beliefs)}, " +
                $"Variational free energy={agent.CalculateVariationalFreeEnergy():F3}");
        }

        agent.SaveResults();
        var statistics = agent.GetStatistics();
        Console.WriteLine($"Average free energy: {statistics.AverageFreeEnergy:F4}");
        Console.WriteLine($"Action distribution: {List(statistics.ActionDistribution)}");
    }

    public static void RunAntColonyDemo()
    {
        Console.WriteLine("\n🐜 Ant Colony C# Demo");
        Console.WriteLine("=====================");
        new AntColonyEnvironment(new EnvironmentConfig()).RunSimulation();
    }

    public static void Run()
    {
        RunReferenceCheck();
        RunSingleAgentDemo();
        RunAntColonyDemo();
    }
}
