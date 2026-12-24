package com.activeinference

import kotlin.math.exp
import kotlin.math.ln
import kotlin.math.max
import kotlin.math.min
import kotlin.random.Random

data class AgentConfig(
    val nStates: Int = 3,
    val nObservations: Int = 3,
    val nActions: Int = 3,
    val randomSeed: Int = 42
) {
    init {
        require(nStates > 0) { "Number of states must be positive" }
        require(nObservations > 0) { "Number of observations must be positive" }
        require(nActions > 0) { "Number of actions must be positive" }
    }
}

/** Generative model of a discrete agent. */
class GenerativeModel(
    /** P(o|s), indexed `[observation][state]` */
    val a: List<List<Double>>,
    /** P(s'|s,a), indexed `[action][state][next state]` */
    val b: List<List<List<Double>>>,
    /** Log preferences over observations, up to a constant */
    val c: List<Double>,
    /** Prior over the first state */
    val d: List<Double>
)

/** Expected free energy of an action: expected = -(pragmatic + epistemic) */
data class ExpectedFreeEnergy(val expected: Double, val pragmatic: Double, val epistemic: Double)

data class AgentStatistics(
    val totalSteps: Int,
    val averageFreeEnergy: Double,
    val actionDistribution: Map<Int, Int>,
    val finalBeliefs: List<Double>
)

open class ActiveInferenceException(message: String) : Exception(message)
class BeliefUpdateError(message: String) : ActiveInferenceException(message)

/**
 * Active Inference Agent. Perception minimizes variational free energy and planning
 * minimizes expected free energy, as defined in FREE_ENERGY.md in the languages
 * directory.
 */
class ActiveInferenceAgent(
    private val config: AgentConfig = AgentConfig(),
    private val model: GenerativeModel = defaultModel(config)
) {
    var beliefs: List<Double> = model.d
        private set
    private var prior: List<Double> = model.d     // prior used by the latest belief update
    private var nextPrior: List<Double> = model.d // prior for the next belief update
    private var lastObservation: Int? = null

    private val actionHistory = mutableListOf<Int>()
    private val freeEnergyHistory = mutableListOf<Double>()

    /** Update beliefs to the exact posterior: q(s) = P(s|o) ∝ P(o|s) p(s) */
    fun updateBeliefs(observation: Int): List<Double> {
        require(observation in 0 until config.nObservations) {
            "Invalid observation index: $observation"
        }
        val joint = model.a[observation].zip(nextPrior) { likelihood, p -> likelihood * p }
        val evidence = joint.sum()
        if (evidence <= 0.0) {
            throw BeliefUpdateError("The model gives this observation no probability")
        }
        prior = nextPrior
        beliefs = joint.map { it / evidence }
        // Unless an action is taken, the next observation is about the same state.
        nextPrior = beliefs
        lastObservation = observation
        return beliefs
    }

    /** Perception: F = E_q[ln q(s) - ln p(s) - ln P(o|s)] for the latest observation */
    fun calculateVariationalFreeEnergy(): Double {
        val observation = lastObservation
            ?: throw ActiveInferenceException("Variational free energy needs an observation")
        val likelihood = model.a[observation]
        return beliefs.indices
            .filter { beliefs[it] > 0.0 }
            .map { beliefs[it] * (ln(beliefs[it]) - ln(prior[it]) - ln(likelihood[it])) }.sum()
    }

    /** Predict beliefs after an action: q(s'|a) */
    fun predictBeliefs(action: Int): List<Double> {
        require(action in 0 until config.nActions) { "Invalid action index: $action" }
        return List(config.nStates) { next ->
            beliefs.indices.map { s -> beliefs[s] * model.b[action][s][next] }.sum()
        }
    }

    /**
     * Planning: G(a) = KL[q(o|a) || p(o)] + E_q(s'|a)[H[P(o|s')]]
     *                = -(pragmatic value + epistemic value)
     */
    fun calculateExpectedFreeEnergy(action: Int): ExpectedFreeEnergy {
        val predicted = predictBeliefs(action)
        val observed = model.a.map { row -> row.zip(predicted) { l, q -> l * q }.sum() }

        // Expected log preference, E_q(o|a)[ln p(o)]
        val logNorm = ln(model.c.map { exp(it) }.sum())
        val pragmatic = observed.zip(model.c) { q, preference -> q * (preference - logNorm) }.sum()

        // Expected information gain about the state, H[q(o|a)] - E_q(s'|a)[H[P(o|s')]]
        val ambiguity = predicted.indices.map { s ->
            predicted[s] * entropy(model.a.map { it[s] })
        }.sum()
        val epistemic = entropy(observed) - ambiguity

        return ExpectedFreeEnergy(-(pragmatic + epistemic), pragmatic, epistemic)
    }

    /** Select the action with the least expected free energy */
    fun selectAction(): Int {
        val efe = List(config.nActions) { calculateExpectedFreeEnergy(it).expected }
        return efe.indices.fold(0) { best, action -> if (efe[action] < efe[best]) action else best }
    }

    /** Execute one perception-action cycle; the predicted beliefs become the next prior */
    fun step(observation: Int): Int {
        updateBeliefs(observation)
        freeEnergyHistory.add(calculateVariationalFreeEnergy())
        val action = selectAction()
        nextPrior = predictBeliefs(action)
        actionHistory.add(action)
        return action
    }

    fun getStatistics() = AgentStatistics(
        totalSteps = actionHistory.size,
        averageFreeEnergy = if (freeEnergyHistory.isEmpty()) 0.0 else freeEnergyHistory.average(),
        actionDistribution = actionHistory.groupingBy { it }.eachCount(),
        finalBeliefs = beliefs
    )

    private fun entropy(probabilities: List<Double>): Double =
        -probabilities.filter { it > 0.0 }.map { it * ln(it) }.sum()

    companion object {
        /** A noisy diagonal likelihood, and actions that stay, move right, move left or explore */
        fun defaultModel(config: AgentConfig): GenerativeModel {
            val random = Random(config.randomSeed)
            val weights = List(config.nObservations) { o ->
                List(config.nStates) { s ->
                    (if (o == s % config.nObservations) 0.7 else 0.1) + random.nextDouble(-0.05, 0.05)
                }
            }
            val stateSums = List(config.nStates) { s -> weights.map { it[s] }.sum() }
            val a = weights.map { row -> row.zip(stateSums) { weight, sum -> weight / sum } }

            val b = List(config.nActions) { action ->
                List(config.nStates) { from ->
                    val target = when (action) {
                        0 -> from
                        1 -> min(config.nStates - 1, from + 1)
                        2 -> max(0, from - 1)
                        else -> null
                    }
                    val row = List(config.nStates) { to -> if (to == target) 0.6 else 0.1 }
                    row.map { it / row.sum() }
                }
            }
            // Prefer the first observation, such as food
            val c = List(config.nObservations) { if (it == 0) 1.0 else 0.0 }
            return GenerativeModel(a, b, c, List(config.nStates) { 1.0 / config.nStates })
        }
    }
}
