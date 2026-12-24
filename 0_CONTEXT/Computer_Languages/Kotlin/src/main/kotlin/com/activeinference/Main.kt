package com.activeinference

import java.util.Locale
import kotlin.random.Random

private fun number(value: Double) = String.format(Locale.ROOT, "%.4f", value)

private fun format(values: List<Double>) = values.joinToString(", ", "[", "]") { number(it) }

/**
 * Run the agent on the model of FREE_ENERGY.md. Observations and actions are printed
 * counting from 1.
 */
fun runReferenceCheck() {
    val transitions = listOf(0.9, 0.1).map { stay ->
        List(4) { from ->
            List(4) { to -> if (to == from) stay else if (to == (from + 1) % 4) 1 - stay else 0.0 }
        }
    }
    val agent = ActiveInferenceAgent(
        AgentConfig(nStates = 4, nObservations = 3, nActions = 2),
        GenerativeModel(
            a = listOf(
                listOf(0.8, 0.1, 0.1, 0.3),
                listOf(0.1, 0.8, 0.1, 0.4),
                listOf(0.1, 0.1, 0.8, 0.3)
            ),
            b = transitions,
            c = listOf(0.0, 0.5, 0.0),
            d = List(4) { 0.25 }
        )
    )

    println("Reference check (see FREE_ENERGY.md):")
    listOf(1, 2, 3, 1, 2).forEachIndexed { i, observation ->
        val action = agent.step(observation - 1)
        val efe = List(2) { agent.calculateExpectedFreeEnergy(it).expected }
        println(
            "Cycle ${i + 1}: Observation=$observation, " +
                "VFE=${number(agent.calculateVariationalFreeEnergy())}, EFE=${format(efe)}, " +
                "Action=${action + 1}, Beliefs=${format(agent.beliefs)}"
        )
    }
}

fun runSingleAgentDemo() {
    println("\n🧠 Single Agent Kotlin Demo")
    val agent = ActiveInferenceAgent()
    val random = Random(42)
    repeat(10) { t ->
        val observation = random.nextInt(3)
        val action = agent.step(observation)
        println(
            "Step ${t + 1}: Observation=$observation, Action=$action, " +
                "Variational free energy=${number(agent.calculateVariationalFreeEnergy())}, " +
                "Beliefs=${format(agent.beliefs)}"
        )
    }
    println("Average free energy: ${number(agent.getStatistics().averageFreeEnergy)}")
}

fun main() {
    runReferenceCheck()
    runSingleAgentDemo()
}
