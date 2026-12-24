package activeinference

import scala.math.{exp, log, max, min}
import scala.util.Random

/**
 * Active Inference Agent Implementation in Scala
 *
 * Perception minimizes variational free energy and planning minimizes expected
 * free energy, as defined in FREE_ENERGY.md in the languages directory.
 */

// Core data types
case class GenerativeModel(
  aMatrix: Vector[Vector[Double]], // Likelihood P(o|s), indexed (observation)(state)
  bMatrix: Vector[Vector[Vector[Double]]], // Transition P(s'|s,a), indexed (action)(state)(next state)
  cVector: Vector[Double], // Log preferences over observations, up to a constant
  dVector: Vector[Double]  // Prior beliefs P(s)
)

case class AgentState(
  beliefs: Vector[Vector[Double]],
  observations: Vector[Int],
  actions: Vector[Int],
  freeEnergy: Vector[Double]
)

case class AgentConfig(
  nStates: Int = 4,
  nObservations: Int = 3,
  nActions: Int = 2,
  precision: Double = 1.0,
  learningRate: Double = 0.1,
  maxIterations: Int = 100
) {
  require(nStates > 0, "Number of states must be positive")
  require(nObservations > 0, "Number of observations must be positive")
  require(nActions > 0, "Number of actions must be positive")
  require(precision > 0, "Precision must be positive")
  require(learningRate > 0 && learningRate <= 1, "Learning rate must be in (0, 1]")
}

/**
 * Active Inference Agent
 */
class ActiveInferenceAgent(config: AgentConfig, model: Option[GenerativeModel] = None) {

  private val random = new Random()

  // Initialize generative model
  private val generativeModel = model.getOrElse(initializeGenerativeModel())
  private var currentBeliefs = generativeModel.dVector
  private var prior = generativeModel.dVector     // prior used by the latest belief update
  private var nextPrior = generativeModel.dVector // prior for the next belief update
  private var lastObservation: Option[Int] = None
  private var history = AgentState(
    beliefs = Vector.empty,
    observations = Vector.empty,
    actions = Vector.empty,
    freeEnergy = Vector.empty
  )

  /**
   * Initialize the generative model matrices
   */
  private def initializeGenerativeModel(): GenerativeModel = {
    // A-matrix: Likelihood P(o|s)
    val aMatrix = Vector.tabulate(config.nObservations, config.nStates) { (o, s) =>
      val isDiagonal = (s % config.nObservations) == o
      val baseProb = if (isDiagonal) 0.8 else 0.2 / (config.nObservations - 1)
      val noise = random.nextDouble() * 0.2 - 0.1 // ±0.1 noise
      max(0.0, min(1.0, baseProb + noise))
    }

    // Normalize P(o|s) over the observations of each state
    val stateSums = aMatrix.transpose.map(_.sum)
    val normalizedAMatrix = aMatrix.map(_.zip(stateSums).map { case (p, sum) => p / sum })

    // B-matrix: State transitions P(s'|s,a)
    val bMatrix = Vector.tabulate(config.nActions, config.nStates, config.nStates) { (a, s, sNext) =>
      val transitionType = (sNext - s + config.nStates) % config.nStates
      (a, transitionType) match {
        case (0, 0) => 0.6  // Stay action
        case (1, 1) => 0.6  // Right action (forward)
        case (2, _) if config.nActions > 2 && transitionType == config.nStates - 1 => 0.6  // Left action
        case _ => 1.0 / config.nStates  // Random exploration
      }
    }

    // Normalize B-matrix
    val normalizedBMatrix = bMatrix.map { actionMatrix =>
      actionMatrix.map { stateRow =>
        val sum = stateRow.sum
        if (sum > 0) stateRow.map(_ / sum) else stateRow
      }
    }

    // C-vector: Log preferences, higher is preferred
    val cVector = Vector.tabulate(config.nObservations) { o =>
      if (o < config.nObservations / 2) 1.0 else 0.1
    }

    // D-vector: Prior beliefs
    val dVector = Vector.fill(config.nStates)(1.0 / config.nStates)

    GenerativeModel(normalizedAMatrix, normalizedBMatrix, cVector, dVector)
  }

  /**
   * Update beliefs based on observation using Bayesian inference
   */
  def updateBeliefs(observation: Int): Vector[Double] = {
    require(observation >= 0 && observation < config.nObservations,
      s"Invalid observation: $observation")

    // Get likelihood for this observation
    val likelihood = generativeModel.aMatrix(observation)

    // Bayesian update: posterior ∝ likelihood × prior
    val posterior = likelihood.zip(nextPrior).map { case (l, p) => l * p }

    // Normalize
    val sum = posterior.sum
    require(sum > 0, "The model gives this observation no probability")
    prior = nextPrior
    currentBeliefs = posterior.map(_ / sum)
    // Unless an action is taken, the next observation is about the same state.
    nextPrior = currentBeliefs
    lastObservation = Some(observation)

    // Update history
    history = history.copy(beliefs = history.beliefs :+ currentBeliefs)

    currentBeliefs
  }

  /**
   * Calculate expected free energy, which planning minimizes:
   * G(a) = KL[q(o|a) || p(o)] + E_q(s'|a)[H[P(o|s')]]
   *      = -(pragmatic value + epistemic value)
   */
  def calculateExpectedFreeEnergy(action: Int): Double = {
    require(action >= 0 && action < config.nActions, s"Invalid action: $action")

    // Predict next beliefs
    val predictedBeliefs = predictBeliefs(action)

    -(calculatePragmaticValue(predictedBeliefs) + calculateEpistemicValue(predictedBeliefs))
  }

  /**
   * Select action by minimizing expected free energy
   */
  def selectAction(): Int = {
    val efes = (0 until config.nActions).map { action =>
      action -> calculateExpectedFreeEnergy(action)
    }

    // Select action with minimum EFE
    val (bestAction, _) = efes.minBy(_._2)
    bestAction
  }

  /**
   * Execute one perception-action cycle
   */
  def step(observation: Int): (Int, Double) = {
    // Update beliefs
    updateBeliefs(observation)

    // Calculate variational free energy
    val fe = calculateVariationalFreeEnergy()
    history = history.copy(freeEnergy = history.freeEnergy :+ fe)

    // Select action
    val action = selectAction()
    nextPrior = predictBeliefs(action) // the state after the action
    history = history.copy(actions = history.actions :+ action)
    history = history.copy(observations = history.observations :+ observation)

    (action, fe)
  }

  /**
   * Predict beliefs after taking an action
   */
  private def predictBeliefs(action: Int): Vector[Double] = {
    val bAction = generativeModel.bMatrix(action)

    // Compute predicted beliefs: P(s') = sum_s P(s'|s,a) * P(s)
    Vector.tabulate(config.nStates) { sNext =>
      (0 until config.nStates).map { s =>
        bAction(s)(sNext) * currentBeliefs(s)
      }.sum
    }
  }

  /**
   * Probability of each observation under predicted beliefs
   */
  private def predictObservations(predictedBeliefs: Vector[Double]): Vector[Double] =
    generativeModel.aMatrix.map(_.zip(predictedBeliefs).map { case (l, p) => l * p }.sum)

  /**
   * Calculate pragmatic value: the expected log preference E_q(o|a)[ln p(o)]
   */
  private def calculatePragmaticValue(predictedBeliefs: Vector[Double]): Double = {
    val logNorm = log(generativeModel.cVector.map(exp).sum)
    predictObservations(predictedBeliefs)
      .zip(generativeModel.cVector)
      .map { case (q, preference) => q * (preference - logNorm) }
      .sum
  }

  /**
   * Calculate epistemic value: the expected information gain about the state,
   * H[q(o|a)] - E_q(s'|a)[H[P(o|s')]]
   */
  private def calculateEpistemicValue(predictedBeliefs: Vector[Double]): Double = {
    val ambiguity = generativeModel.aMatrix.transpose
      .zip(predictedBeliefs)
      .map { case (likelihood, p) => p * calculateEntropy(likelihood) }
      .sum
    calculateEntropy(predictObservations(predictedBeliefs)) - ambiguity
  }

  /**
   * Calculate variational free energy, which perception minimizes, for the latest
   * observation: F = E_q[ln q(s) - ln p(s) - ln P(o|s)]
   */
  def calculateVariationalFreeEnergy(): Double = {
    val observation = lastObservation.getOrElse(
      throw new IllegalStateException("Variational free energy needs an observation"))
    val likelihood = generativeModel.aMatrix(observation)
    currentBeliefs.indices
      .filter(currentBeliefs(_) > 0)
      .map(s => currentBeliefs(s) * (log(currentBeliefs(s)) - log(prior(s)) - log(likelihood(s))))
      .sum
  }

  /**
   * Calculate entropy of belief distribution
   */
  private def calculateEntropy(beliefs: Vector[Double]): Double = {
    -beliefs.filter(_ > 0).map(p => p * log(p)).sum
  }

  /**
   * Get current beliefs
   */
  def getBeliefs: Vector[Double] = currentBeliefs

  /**
   * Get agent history
   */
  def getHistory: AgentState = history

  /**
   * Get agent statistics
   */
  def getStatistics: Map[String, Any] = {
    Map(
      "totalSteps" -> history.actions.length,
      "currentBeliefs" -> currentBeliefs,
      "totalObservations" -> history.observations.length,
      "averageFreeEnergy" -> (if (history.freeEnergy.nonEmpty) history.freeEnergy.sum / history.freeEnergy.length else 0.0),
      "beliefEntropy" -> calculateEntropy(currentBeliefs),
      "config" -> config
    )
  }

  /**
   * Print agent statistics
   */
  def printStatistics(): Unit = {
    val averageFreeEnergy =
      if (history.freeEnergy.nonEmpty) history.freeEnergy.sum / history.freeEnergy.length else 0.0
    println("Active Inference Agent Statistics:")
    println("===================================")
    println(s"States: ${config.nStates}, Observations: ${config.nObservations}, Actions: ${config.nActions}")
    println(f"Precision: ${config.precision}%.2f, Learning Rate: ${config.learningRate}%.2f")
    println(s"Total steps: ${history.actions.length}")
    print("Final beliefs: [")
    currentBeliefs.zipWithIndex.foreach { case (belief, i) =>
      print(f"$belief%.3f")
      if (i < currentBeliefs.length - 1) print(", ")
    }
    println("]")
    println(f"Average free energy: $averageFreeEnergy%.4f")
    println(f"Belief entropy: ${calculateEntropy(currentBeliefs)}%.4f")
  }
}

/**
 * Demonstration object
 */
object ActiveInferenceDemo {
  private val random = new Random()

  /**
   * Run the agent on the model of FREE_ENERGY.md. Observations and actions are
   * printed counting from 1.
   */
  def runReferenceCheck(): Unit = {
    val model = GenerativeModel(
      aMatrix = Vector(
        Vector(0.8, 0.1, 0.1, 0.3),
        Vector(0.1, 0.8, 0.1, 0.4),
        Vector(0.1, 0.1, 0.8, 0.3)
      ),
      bMatrix = Vector(0.9, 0.1).map { stay =>
        Vector.tabulate(4, 4) { (s, sNext) =>
          if (sNext == s) stay else if (sNext == (s + 1) % 4) 1 - stay else 0.0
        }
      },
      cVector = Vector(0.0, 0.5, 0.0),
      dVector = Vector.fill(4)(0.25)
    )
    val agent = new ActiveInferenceAgent(AgentConfig(), Some(model))
    def list(values: Seq[Double]): String = values.map(v => f"$v%.4f").mkString("[", ", ", "]")

    println("Reference check (see FREE_ENERGY.md):")
    for ((observation, i) <- Seq(1, 2, 3, 1, 2).zipWithIndex) {
      val (action, vfe) = agent.step(observation - 1)
      val efe = (0 until 2).map(agent.calculateExpectedFreeEnergy)
      println(f"Cycle ${i + 1}: Observation=$observation, VFE=$vfe%.4f, EFE=${list(efe)}, " +
        s"Action=${action + 1}, Beliefs=${list(agent.getBeliefs)}")
    }
    println()
  }

  def run(): Unit = {
    println("🧠 Active Inference Scala Implementation")
    println("=======================================")
    println()

    // Create agent
    val config = AgentConfig(nStates = 3, nObservations = 3, nActions = 2)
    val agent = new ActiveInferenceAgent(config)

    println(s"Creating agent with ${config.nStates} states, ${config.nObservations} observations, ${config.nActions} actions...")
    println()

    // Print initial beliefs
    val initialBeliefs = agent.getBeliefs
    print("Initial beliefs: [")
    initialBeliefs.zipWithIndex.foreach { case (belief, i) =>
      print(f"$belief%.3f")
      if (i < initialBeliefs.length - 1) print(", ")
    }
    println("]")
    println()

    // Run simulation
    val nSteps = 10
    println(s"Running simulation for $nSteps steps...")
    println()

    for (step <- 1 to nSteps) {
      // Generate random observation
      val observation = random.nextInt(config.nObservations)

      println(s"Step $step:")
      println(s"  Observation: $observation")

      // Execute perception-action cycle
      val (action, freeEnergy) = agent.step(observation)

      println(s"  Selected action: $action")

      // Print current beliefs
      val currentBeliefs = agent.getBeliefs
      print("  Updated beliefs: [")
      currentBeliefs.zipWithIndex.foreach { case (belief, i) =>
        print(f"$belief%.3f")
        if (i < currentBeliefs.length - 1) print(", ")
      }
      println("]")
      println(f"  Free energy: $freeEnergy%.4f")
      println()
    }

    // Print final statistics
    println()
    agent.printStatistics()

    println()
    println("✅ Scala Active Inference simulation completed!")
  }

  def runMultiAgentDemo(): Unit = {
    println()
    println("🐜 Multi-Agent Scala Demo")
    println("=========================")
    println()

    val nAgents = 3
    val agents = (1 to nAgents).map(_ => new ActiveInferenceAgent(AgentConfig()))

    // Run multi-agent simulation
    for (step <- 1 to 5) {
      println(s"Multi-agent Step $step:")

      agents.zipWithIndex.foreach { case (agent, i) =>
        val observation = random.nextInt(3)
        val (action, _) = agent.step(observation)

        val beliefs = agent.getBeliefs
        val maxBelief = beliefs.max

        println(f"  Agent ${i + 1}: Obs=$observation, Action=$action, Best Belief=$maxBelief%.3f")
      }
      println()
    }

    println("✅ Multi-agent simulation completed!")
  }

  // Run demo if this file is executed directly
  def main(args: Array[String]): Unit = {
    runReferenceCheck()
    run()
    runMultiAgentDemo()
  }
}
