import java.util.*;
import java.util.stream.Collectors;

/**
 * A discrete generative model.
 *
 * @param a P(o|s), indexed [observation][state]
 * @param b P(s'|s,a), indexed [action][state][next state]
 * @param c log preferences over observations, up to a constant
 * @param d prior over the first state
 */
record GenerativeModel(double[][] a, double[][][] b, double[] c, double[] d) {
}

/**
 * An ant that perceives by minimizing variational free energy and plans by minimizing
 * expected free energy, as defined in ../FREE_ENERGY.md.
 */
class Ant {
    static final List<String> CUES = List.of("food", "pheromone", "danger");
    static final List<String> ACTIONS = List.of("forage", "return", "communicate", "explore");

    /** The ant is in one of three places, each with its usual cue, and prefers food. */
    private static final GenerativeModel FORAGING = new GenerativeModel(
            new double[][] {{0.8, 0.1, 0.1}, {0.1, 0.8, 0.1}, {0.1, 0.1, 0.8}},
            new double[][][] {
                {{0.7, 0.2, 0.1}, {0.5, 0.4, 0.1}, {0.3, 0.2, 0.5}},
                {{0.1, 0.8, 0.1}, {0.1, 0.8, 0.1}, {0.1, 0.7, 0.2}},
                {{0.4, 0.5, 0.1}, {0.2, 0.7, 0.1}, {0.1, 0.4, 0.5}},
                {{0.4, 0.3, 0.3}, {0.4, 0.3, 0.3}, {0.4, 0.4, 0.2}}
            },
            new double[] {2.0, 1.0, 0.0},
            new double[] {1.0 / 3, 1.0 / 3, 1.0 / 3});

    private final GenerativeModel model;
    private double[] beliefs;
    private double[] prior;      // prior used by the latest belief update
    private double[] nextPrior;  // prior for the next belief update
    private int lastObservation = -1;

    public Ant() {
        this(FORAGING);
    }

    public Ant(GenerativeModel model) {
        this.model = model;
        this.beliefs = model.d();
        this.prior = model.d();
        this.nextPrior = model.d();
    }

    public double[] getBeliefs() {
        return beliefs.clone();
    }

    /**
     * Updates the beliefs to the exact posterior, q(s) proportional to P(o|s) p(s).
     *
     * @param observation The index of the observation.
     */
    public void updateBeliefs(int observation) {
        double[] posterior = new double[nextPrior.length];
        double evidence = 0.0;
        for (int s = 0; s < posterior.length; s++) {
            posterior[s] = model.a()[observation][s] * nextPrior[s];
            evidence += posterior[s];
        }
        if (evidence <= 0.0) {
            throw new IllegalArgumentException("The model gives this observation no probability");
        }
        for (int s = 0; s < posterior.length; s++) {
            posterior[s] /= evidence;
        }
        prior = nextPrior;
        beliefs = posterior;
        // Unless an action is taken, the next observation is about the same state.
        nextPrior = posterior;
        lastObservation = observation;
    }

    /**
     * Perception: F = E_q[ln q(s) - ln p(s) - ln P(o|s)] for the latest observation.
     *
     * @return The variational free energy, in nats.
     */
    public double calculateVariationalFreeEnergy() {
        if (lastObservation < 0) {
            throw new IllegalStateException("Variational free energy needs an observation");
        }
        double freeEnergy = 0.0;
        for (int s = 0; s < beliefs.length; s++) {
            double q = beliefs[s];
            if (q > 0.0) {
                freeEnergy += q * (Math.log(q) - Math.log(prior[s])
                        - Math.log(model.a()[lastObservation][s]));
            }
        }
        return freeEnergy;
    }

    /**
     * Predicts beliefs after an action, q(s'|a).
     */
    private double[] predictBeliefs(int action) {
        double[] predicted = new double[beliefs.length];
        for (int s = 0; s < beliefs.length; s++) {
            for (int next = 0; next < beliefs.length; next++) {
                predicted[next] += beliefs[s] * model.b()[action][s][next];
            }
        }
        return predicted;
    }

    /**
     * Planning: G(a) = KL[q(o|a) || p(o)] + E_q(s'|a)[H[P(o|s')]], risk plus ambiguity.
     *
     * @param action The index of the action to evaluate.
     * @return The expected free energy, in nats.
     */
    public double calculateExpectedFreeEnergy(int action) {
        double[] predicted = predictBeliefs(action);
        double logNorm = Math.log(Arrays.stream(model.c()).map(Math::exp).sum());
        double risk = 0.0;
        double ambiguity = 0.0;
        for (int o = 0; o < model.a().length; o++) {
            double qO = 0.0;
            for (int s = 0; s < predicted.length; s++) {
                double likelihood = model.a()[o][s];
                qO += likelihood * predicted[s];
                if (likelihood > 0.0) {
                    ambiguity -= predicted[s] * likelihood * Math.log(likelihood);
                }
            }
            if (qO > 0.0) {
                risk += qO * (Math.log(qO) - (model.c()[o] - logNorm));
            }
        }
        return risk + ambiguity;
    }

    /**
     * Selects the action with the least expected free energy.
     *
     * @return The index of the action.
     */
    public int selectAction() {
        int best = 0;
        for (int action = 1; action < model.b().length; action++) {
            if (calculateExpectedFreeEnergy(action) < calculateExpectedFreeEnergy(best)) {
                best = action;
            }
        }
        return best;
    }

    /**
     * Runs one perception-action cycle. The predicted beliefs become the next prior.
     *
     * @param observation The index of the observation.
     * @return The index of the chosen action.
     */
    public int step(int observation) {
        updateBeliefs(observation);
        int action = selectAction();
        nextPrior = predictBeliefs(action);
        return action;
    }
}

/**
 * Represents a colony of ants and manages the simulation environment.
 */
public class AntColony {
    private final List<Ant> ants;
    private final Map<String, Double> environment;
    private final Random random;

    /**
     * Initializes an AntColony with a specified number of ants.
     *
     * @param antCount The number of ants in the colony.
     */
    public AntColony(int antCount) {
        this.ants = new ArrayList<>();
        for (int i = 0; i < antCount; i++) {
            ants.add(new Ant());
        }
        this.environment = initializeEnvironment();
        this.random = new Random();
    }

    /**
     * Initializes the environment with default values.
     *
     * @return A map representing the environment.
     */
    private Map<String, Double> initializeEnvironment() {
        Map<String, Double> env = new HashMap<>();
        env.put("food", 0.5);
        env.put("pheromone", 0.2);
        env.put("danger", 0.1);
        return env;
    }

    /**
     * Runs the simulation for a specified number of steps.
     *
     * @param steps The number of simulation steps.
     */
    public void runSimulation(int steps) {
        for (int step = 1; step <= steps; step++) {
            System.out.println("Step " + step);
            double freeEnergy = 0.0;
            for (Ant ant : ants) {
                // Active Inference loop
                int action = ant.step(getObservation());
                freeEnergy += ant.calculateVariationalFreeEnergy();
                executeAction(Ant.ACTIONS.get(action));
            }
            System.out.printf(Locale.ROOT, "Average variational free energy: %.3f%n",
                    freeEnergy / ants.size());
            updateEnvironment();
        }
    }

    /**
     * Draws the cue an ant notices, with probability proportional to its strength.
     *
     * @return The index of the cue in Ant.CUES.
     */
    private int getObservation() {
        double remaining = random.nextDouble()
                * Ant.CUES.stream().mapToDouble(environment::get).sum();
        for (int cue = 0; cue < Ant.CUES.size() - 1; cue++) {
            remaining -= environment.get(Ant.CUES.get(cue));
            if (remaining < 0) {
                return cue;
            }
        }
        return Ant.CUES.size() - 1;
    }

    /**
     * Executes the specified action and updates the environment accordingly.
     *
     * @param action The action to execute.
     */
    private void executeAction(String action) {
        System.out.println("Executing action: " + action);
        switch (action) {
            case "forage":
                environment.put("food", Math.max(0.0, environment.get("food") - 0.1));
                break;
            case "return":
                environment.put("pheromone", Math.min(1.0, environment.get("pheromone") + 0.1));
                break;
            case "communicate":
                environment.put("pheromone", Math.min(1.0, environment.get("pheromone") + 0.05));
                break;
            case "explore":
                environment.put("food", Math.min(1.0, environment.get("food") + 0.05));
                environment.put("danger", Math.max(0.0, environment.get("danger") - 0.02));
                break;
            default:
                System.out.println("Unknown action: " + action);
                break;
        }
    }

    /**
     * Updates the environment by simulating random changes.
     */
    private void updateEnvironment() {
        environment.replaceAll((key, value) -> {
            double change = (random.nextDouble() - 0.5) * 0.1;
            return Math.max(0.0, Math.min(1.0, value + change));
        });
    }

    /**
     * Runs an ant on the model of ../FREE_ENERGY.md. Observations and actions are printed
     * counting from 1.
     */
    static void runReferenceCheck() {
        double[] stay = {0.9, 0.1};
        double[][][] b = new double[2][4][4];
        for (int action = 0; action < 2; action++) {
            for (int s = 0; s < 4; s++) {
                b[action][s][s] = stay[action];
                b[action][s][(s + 1) % 4] = 1 - stay[action];
            }
        }
        Ant ant = new Ant(new GenerativeModel(
                new double[][] {{0.8, 0.1, 0.1, 0.3}, {0.1, 0.8, 0.1, 0.4}, {0.1, 0.1, 0.8, 0.3}},
                b, new double[] {0.0, 0.5, 0.0}, new double[] {0.25, 0.25, 0.25, 0.25}));

        System.out.println("Reference check (see FREE_ENERGY.md):");
        int[] observations = {1, 2, 3, 1, 2};
        for (int i = 0; i < observations.length; i++) {
            int action = ant.step(observations[i] - 1);
            System.out.printf(Locale.ROOT,
                    "Cycle %d: Observation=%d, VFE=%.4f, EFE=%s, Action=%d, Beliefs=%s%n",
                    i + 1, observations[i], ant.calculateVariationalFreeEnergy(),
                    format(ant.calculateExpectedFreeEnergy(0), ant.calculateExpectedFreeEnergy(1)),
                    action + 1, format(ant.getBeliefs()));
        }
    }

    private static String format(double... values) {
        return Arrays.stream(values)
                .mapToObj(v -> String.format(Locale.ROOT, "%.4f", v))
                .collect(Collectors.joining(", ", "[", "]"));
    }

    /**
     * The main method to start the AntColony simulation.
     *
     * @param args Command-line arguments.
     */
    public static void main(String[] args) {
        runReferenceCheck();
        AntColony colony = new AntColony(10);
        colony.runSimulation(100);
    }
}