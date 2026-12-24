import Foundation

/**
 * Active Inference Implementation in Swift
 *
 * Perception minimizes variational free energy and planning minimizes expected
 * free energy, as defined in ../FREE_ENERGY.md.
 */

// MARK: - Core Data Structures

struct GenerativeModel {
    let aMatrix: [[Double]]  // Likelihood P(o|s), indexed [observation][state]
    let bMatrix: [[[Double]]] // Transition P(s'|s,a), indexed [action][state][next state]
    let cVector: [Double]    // Log preferences over observations, up to a constant
    let dVector: [Double]    // Prior beliefs P(s)

    init(aMatrix: [[Double]], bMatrix: [[[Double]]], cVector: [Double], dVector: [Double]) {
        self.aMatrix = aMatrix
        self.bMatrix = bMatrix
        self.cVector = cVector
        self.dVector = dVector
    }
}

struct AgentState {
    var beliefs: [[Double]]
    var observations: [Int]
    var actions: [Int]
    var freeEnergy: [Double]

    init(beliefs: [[Double]] = [], observations: [Int] = [], actions: [Int] = [], freeEnergy: [Double] = []) {
        self.beliefs = beliefs
        self.observations = observations
        self.actions = actions
        self.freeEnergy = freeEnergy
    }
}

struct AgentConfig {
    let nStates: Int
    let nObservations: Int
    let nActions: Int
    let precision: Double
    let learningRate: Double
    let maxIterations: Int

    init(nStates: Int = 4, nObservations: Int = 3, nActions: Int = 2,
         precision: Double = 1.0, learningRate: Double = 0.1, maxIterations: Int = 100) {
        precondition(nStates > 0, "Number of states must be positive")
        precondition(nObservations > 0, "Number of observations must be positive")
        precondition(nActions > 0, "Number of actions must be positive")
        precondition(precision > 0, "Precision must be positive")
        precondition(learningRate > 0 && learningRate <= 1, "Learning rate must be in (0, 1]")

        self.nStates = nStates
        self.nObservations = nObservations
        self.nActions = nActions
        self.precision = precision
        self.learningRate = learningRate
        self.maxIterations = maxIterations
    }
}

// MARK: - Active Inference Agent

class ActiveInferenceAgent {
    private let config: AgentConfig
    private let generativeModel: GenerativeModel
    private var currentBeliefs: [Double]
    private var prior: [Double]      // Prior used by the latest belief update
    private var nextPrior: [Double]  // Prior for the next belief update
    private var lastObservation: Int?
    private var history: AgentState

    init(config: AgentConfig = AgentConfig(), model: GenerativeModel? = nil) {
        self.config = config
        self.generativeModel = model ?? Self.initializeGenerativeModel(config: config)
        self.currentBeliefs = generativeModel.dVector
        self.prior = generativeModel.dVector
        self.nextPrior = generativeModel.dVector
        self.history = AgentState(beliefs: [generativeModel.dVector])
    }

    // MARK: - Generative Model Initialization

    private static func initializeGenerativeModel(config: AgentConfig) -> GenerativeModel {
        // A-matrix: Likelihood P(o|s)
        let aMatrix = (0..<config.nObservations).map { o in
            (0..<config.nStates).map { s -> Double in
                // Diagonal structure with noise
                let isDiagonal = (s % config.nObservations) == o
                let baseProb = isDiagonal ? 0.8 : 0.2 / Double(config.nObservations - 1)
                let noise = Double.random(in: -0.1...0.1) // ±0.1 noise
                return max(0.0, min(1.0, baseProb + noise))
            }
        }

        // Normalize P(o|s) over the observations of each state
        let stateSums = (0..<config.nStates).map { s in aMatrix.reduce(0.0) { $0 + $1[s] } }
        let normalizedAMatrix = aMatrix.map { row in zip(row, stateSums).map { $0 / $1 } }

        // B-matrix: State transitions P(s'|s,a)
        let bMatrix = (0..<config.nActions).map { a in
            (0..<config.nStates).map { s in
                (0..<config.nStates).map { sNext -> Double in
                    let transitionType = (sNext - s + config.nStates) % config.nStates
                    switch (a, transitionType) {
                    case (0, 0): return 0.6  // Stay action
                    case (1, 1): return 0.6  // Right action (forward)
                    case (2, _) where config.nActions > 2 && transitionType == config.nStates - 1: return 0.6  // Left action
                    default: return 1.0 / Double(config.nStates)  // Random exploration
                    }
                }
            }
        }

        // Normalize B-matrix
        let normalizedBMatrix = bMatrix.map { actionMatrix in
            actionMatrix.map { stateRow in
                let sum = stateRow.reduce(0, +)
                return sum > 0 ? stateRow.map { $0 / sum } : stateRow
            }
        }

        // C-vector: Log preferences, higher is preferred
        let cVector = (0..<config.nObservations).map { o -> Double in
            o < config.nObservations / 2 ? 1.0 : 0.1
        }

        // D-vector: Prior beliefs
        let dVector = Array(repeating: 1.0 / Double(config.nStates), count: config.nStates)

        return GenerativeModel(
            aMatrix: normalizedAMatrix,
            bMatrix: normalizedBMatrix,
            cVector: cVector,
            dVector: dVector
        )
    }

    // MARK: - Core Active Inference Methods

    /// Update beliefs based on observation using Bayesian inference
    @discardableResult
    func updateBeliefs(observation: Int) -> [Double] {
        precondition(observation >= 0 && observation < config.nObservations,
                    "Invalid observation: \(observation)")

        // Get likelihood for this observation
        let likelihood = generativeModel.aMatrix[observation]

        // Bayesian update: posterior ∝ likelihood × prior
        let posterior = zip(likelihood, nextPrior).map { $0 * $1 }

        // Normalize
        let sum = posterior.reduce(0, +)
        precondition(sum > 0, "The model gives this observation no probability")
        prior = nextPrior
        currentBeliefs = posterior.map { $0 / sum }
        // Unless an action is taken, the next observation is about the same state.
        nextPrior = currentBeliefs
        lastObservation = observation

        // Update history
        history.beliefs.append(currentBeliefs)

        return currentBeliefs
    }

    /// Calculate expected free energy, which planning minimizes:
    /// G(a) = KL[q(o|a) || p(o)] + E_q(s'|a)[H[P(o|s')]]
    ///      = -(pragmatic value + epistemic value)
    func calculateExpectedFreeEnergy(action: Int) -> Double {
        precondition(action >= 0 && action < config.nActions, "Invalid action: \(action)")

        // Predict next beliefs
        let predictedBeliefs = predictBeliefs(action: action)

        return -(calculatePragmaticValue(predictedBeliefs: predictedBeliefs)
            + calculateEpistemicValue(predictedBeliefs: predictedBeliefs))
    }

    /// Select action by minimizing expected free energy
    func selectAction() -> Int {
        let efes = (0..<config.nActions).map { action -> (Int, Double) in
            (action, calculateExpectedFreeEnergy(action: action))
        }

        // Select action with minimum EFE
        let (bestAction, _) = efes.min { $0.1 < $1.1 }!
        return bestAction
    }

    /// Execute one perception-action cycle
    func step(observation: Int) -> (Int, Double) {
        // Update beliefs
        updateBeliefs(observation: observation)

        // Calculate variational free energy
        let fe = calculateVariationalFreeEnergy()
        history.freeEnergy.append(fe)

        // Select action
        let action = selectAction()
        nextPrior = predictBeliefs(action: action)  // The state after the action
        history.actions.append(action)
        history.observations.append(observation)

        return (action, fe)
    }

    /// Predict beliefs after taking an action
    private func predictBeliefs(action: Int) -> [Double] {
        let bAction = generativeModel.bMatrix[action]

        // Compute predicted beliefs: P(s') = sum_s P(s'|s,a) * P(s)
        return (0..<config.nStates).map { sNext in
            (0..<config.nStates).reduce(0.0) { sum, s in
                sum + bAction[s][sNext] * currentBeliefs[s]
            }
        }
    }

    /// Probability of each observation under predicted beliefs
    private func predictObservations(predictedBeliefs: [Double]) -> [Double] {
        return generativeModel.aMatrix.map { row in
            zip(row, predictedBeliefs).reduce(0.0) { $0 + $1.0 * $1.1 }
        }
    }

    /// Calculate pragmatic value: the expected log preference E_q(o|a)[ln p(o)]
    private func calculatePragmaticValue(predictedBeliefs: [Double]) -> Double {
        let logNorm = log(generativeModel.cVector.reduce(0.0) { $0 + exp($1) })
        return zip(predictObservations(predictedBeliefs: predictedBeliefs), generativeModel.cVector)
            .reduce(0.0) { $0 + $1.0 * ($1.1 - logNorm) }
    }

    /// Calculate epistemic value: the expected information gain about the state,
    /// H[q(o|a)] - E_q(s'|a)[H[P(o|s')]]
    private func calculateEpistemicValue(predictedBeliefs: [Double]) -> Double {
        var ambiguity = 0.0
        for state in 0..<config.nStates {
            let likelihood = generativeModel.aMatrix.map { $0[state] }
            ambiguity += predictedBeliefs[state] * calculateEntropy(beliefs: likelihood)
        }
        return calculateEntropy(beliefs: predictObservations(predictedBeliefs: predictedBeliefs))
            - ambiguity
    }

    /// Calculate variational free energy, which perception minimizes, for the latest
    /// observation: F = E_q[ln q(s) - ln p(s) - ln P(o|s)]
    func calculateVariationalFreeEnergy() -> Double {
        guard let observation = lastObservation else {
            preconditionFailure("Variational free energy needs an observation")
        }
        let likelihood = generativeModel.aMatrix[observation]
        var freeEnergy = 0.0
        for (s, q) in currentBeliefs.enumerated() where q > 0 {
            freeEnergy += q * (log(q) - log(prior[s]) - log(likelihood[s]))
        }
        return freeEnergy
    }

    /// Calculate entropy of belief distribution
    private func calculateEntropy(beliefs: [Double]) -> Double {
        return beliefs.filter { $0 > 0 }.reduce(0.0) { $0 - $1 * log($1) }
    }

    // MARK: - Public Interface

    /// Get current beliefs
    func getBeliefs() -> [Double] {
        return currentBeliefs
    }

    /// Get agent history
    func getHistory() -> AgentState {
        return history
    }

    /// Get agent statistics
    func getStatistics() -> [String: Any] {
        return [
            "totalSteps": history.actions.count,
            "currentBeliefs": currentBeliefs,
            "totalObservations": history.observations.count,
            "averageFreeEnergy": history.freeEnergy.isEmpty ? 0.0 :
                history.freeEnergy.reduce(0, +) / Double(history.freeEnergy.count),
            "beliefEntropy": calculateEntropy(beliefs: currentBeliefs),
            "config": config
        ]
    }

    /// Print agent statistics
    func printStatistics() {
        let stats = getStatistics()
        print("Active Inference Agent Statistics:")
        print("===================================")
        print("States: \(config.nStates), Observations: \(config.nObservations), Actions: \(config.nActions)")
        print("Precision: \(String(format: "%.2f", config.precision)), Learning Rate: \(String(format: "%.2f", config.learningRate))")
        print("Total steps: \(stats["totalSteps"] as! Int)")
        print("Final beliefs: [", terminator: "")
        for (i, belief) in currentBeliefs.enumerated() {
            print(String(format: "%.3f", belief), terminator: i < currentBeliefs.count - 1 ? ", " : "")
        }
        print("]")
        print("Average free energy: \(String(format: "%.4f", stats["averageFreeEnergy"] as! Double))")
        print("Belief entropy: \(String(format: "%.4f", stats["beliefEntropy"] as! Double))")
    }
}

// MARK: - Demonstration

struct ActiveInferenceDemo {
    /// Run the agent on the model of ../FREE_ENERGY.md. Observations and actions are
    /// printed counting from 1.
    static func runReferenceCheck() {
        let transitions = [0.9, 0.1].map { (stay: Double) -> [[Double]] in
            (0..<4).map { s -> [Double] in
                (0..<4).map { sNext -> Double in
                    if sNext == s { return stay }
                    return sNext == (s + 1) % 4 ? 1 - stay : 0
                }
            }
        }
        let model = GenerativeModel(
            aMatrix: [[0.8, 0.1, 0.1, 0.3], [0.1, 0.8, 0.1, 0.4], [0.1, 0.1, 0.8, 0.3]],
            bMatrix: transitions,
            cVector: [0, 0.5, 0],
            dVector: [0.25, 0.25, 0.25, 0.25]
        )
        let agent = ActiveInferenceAgent(config: AgentConfig(), model: model)
        func number(_ value: Double) -> String { String(format: "%.4f", value) }
        func list(_ values: [Double]) -> String {
            "[" + values.map(number).joined(separator: ", ") + "]"
        }

        print("Reference check (see FREE_ENERGY.md):")
        for (i, observation) in [1, 2, 3, 1, 2].enumerated() {
            let (action, vfe) = agent.step(observation: observation - 1)
            let efe = (0..<2).map { agent.calculateExpectedFreeEnergy(action: $0) }
            print("Cycle \(i + 1): Observation=\(observation), VFE=\(number(vfe)), "
                + "EFE=\(list(efe)), Action=\(action + 1), Beliefs=\(list(agent.getBeliefs()))")
        }
        print()
    }

    static func run() {
        print("🧠 Active Inference Swift Implementation")
        print("=======================================")
        print()

        // Create agent
        let config = AgentConfig(nStates: 3, nObservations: 3, nActions: 2)
        let agent = ActiveInferenceAgent(config: config)

        print("Creating agent with \(config.nStates) states, \(config.nObservations) observations, \(config.nActions) actions...")
        print()

        // Print initial beliefs
        let initialBeliefs = agent.getBeliefs()
        print("Initial beliefs: [", terminator: "")
        for (i, belief) in initialBeliefs.enumerated() {
            print(String(format: "%.3f", belief), terminator: i < initialBeliefs.count - 1 ? ", " : "")
        }
        print("]")
        print()

        // Run simulation
        let nSteps = 10
        print("Running simulation for \(nSteps) steps...")
        print()

        for step in 1...nSteps {
            // Generate random observation
            let observation = Int.random(in: 0..<config.nObservations)

            print("Step \(step):")
            print("  Observation: \(observation)")

            // Execute perception-action cycle
            let (action, freeEnergy) = agent.step(observation: observation)

            print("  Selected action: \(action)")

            // Print current beliefs
            let currentBeliefs = agent.getBeliefs()
            print("  Updated beliefs: [", terminator: "")
            for (i, belief) in currentBeliefs.enumerated() {
                print(String(format: "%.3f", belief), terminator: i < currentBeliefs.count - 1 ? ", " : "")
            }
            print("]")
            print("  Free energy: \(String(format: "%.4f", freeEnergy))")
            print()
        }

        // Print final statistics
        print()
        agent.printStatistics()

        print()
        print("✅ Swift Active Inference simulation completed!")
    }

    static func runMultiAgentDemo() {
        print()
        print("🐜 Multi-Agent Swift Demo")
        print("=========================")
        print()

        let nAgents = 3
        let agents = (0..<nAgents).map { _ in ActiveInferenceAgent() }

        // Run multi-agent simulation
        for step in 1...5 {
            print("Multi-agent Step \(step):")

            for (i, agent) in agents.enumerated() {
                let observation = Int.random(in: 0..<3)
                let (action, _) = agent.step(observation: observation)

                let beliefs = agent.getBeliefs()
                let maxBelief = beliefs.max() ?? 0.0

                print(String(format: "  Agent \(i + 1): Obs=\(observation), Action=\(action), Best Belief=%.3f", maxBelief))
            }
            print()
        }

        print("✅ Multi-agent simulation completed!")
    }
}

// MARK: - Main Execution

// Run demo if this file is executed directly
ActiveInferenceDemo.runReferenceCheck()
ActiveInferenceDemo.run()
ActiveInferenceDemo.runMultiAgentDemo()
