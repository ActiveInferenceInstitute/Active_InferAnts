#include "ActiveInferenceAgent.h"
#include <iostream>
#include <iomanip>
#include <algorithm>
#include <numeric>
#include <random>
#include <cmath>
#include <sstream>

// Implementation starts here

// ActiveInferenceAgent implementation
ActiveInferenceAgent::ActiveInferenceAgent(const AgentConfig& config)
    : config(config), rng(std::random_device{}()) {
    this->config.validate();
    initializeGenerativeModel();
    initializeBeliefState();
}

ActiveInferenceAgent::ActiveInferenceAgent()
    : ActiveInferenceAgent(AgentConfig{}) {
}

void ActiveInferenceAgent::initializeGenerativeModel() {
    log("Initializing generative model...");

    initializeLikelihoodMatrix();
    initializeTransitionMatrices();
    initializePreferenceVector();
    initializePriorVector();

    log("Generative model initialized successfully");
}

void ActiveInferenceAgent::initializeLikelihoodMatrix() {
    // Initialize A matrix (observation likelihood p(o|s))
    A = SimpleMatrix(config.nObservations, config.nStates);

    // Simple diagonal structure with some noise
    for (size_t o = 0; o < static_cast<size_t>(config.nObservations); ++o) {
        for (size_t s = 0; s < static_cast<size_t>(config.nStates); ++s) {
            if (o == s % static_cast<size_t>(config.nObservations)) {
                A(o, s) = 0.8;  // High probability for matching observation
            } else {
                A(o, s) = 0.2 / (static_cast<size_t>(config.nObservations) - 1);  // Low probability for others
            }
        }
    }
}

void ActiveInferenceAgent::initializeTransitionMatrices() {
    // Initialize B matrices (state transition p(s'|s,a))
    B.resize(config.nActions);

    for (int a = 0; a < config.nActions; ++a) {
        B[a] = SimpleMatrix(config.nStates, config.nStates);

        // Simple transition model with action bias
        for (size_t s = 0; s < static_cast<size_t>(config.nStates); ++s) {
            for (size_t s_next = 0; s_next < static_cast<size_t>(config.nStates); ++s_next) {
                if (s_next == (s + a + 1) % config.nStates) {
                    B[a](s_next, s) = 0.7;  // Likely to move forward by action amount
                } else if (s_next == s) {
                    B[a](s_next, s) = 0.2;  // Some probability of staying
                } else {
                    B[a](s_next, s) = 0.1 / (config.nStates - 2);  // Low probability for others
                }
            }
        }
    }
}

void ActiveInferenceAgent::initializePreferenceVector() {
    // Initialize C vector (log preferences: higher is preferred)
    C = SimpleVector(config.nObservations);

    // Prefer first observation type
    for (size_t i = 0; i < static_cast<size_t>(config.nObservations); ++i) {
        C(i) = (i == 0) ? 0.5 : 0.0;
    }
}

void ActiveInferenceAgent::initializePriorVector() {
    // Initialize D vector (prior beliefs p(s))
    D = SimpleVector(config.nStates);

    // Uniform prior
    double uniform_prob = 1.0 / config.nStates;
    for (size_t i = 0; i < static_cast<size_t>(config.nStates); ++i) {
        D(i) = uniform_prob;
    }
}

void ActiveInferenceAgent::initializeBeliefState() {
    // Initialize current beliefs to prior
    currentBeliefs = prior = nextPrior = D;
    lastObservation = -1;
}

SimpleVector ActiveInferenceAgent::updateBeliefs(int observation) {
    if (observation < 0 || observation >= config.nObservations) {
        throw BeliefUpdateError("Invalid observation index " + std::to_string(observation));
    }

    // Bayesian belief update: P(s|o) ∝ P(o|s) * P(s)
    SimpleVector likelihood = getObservationLikelihood(observation);
    SimpleVector posterior(config.nStates);

    for (size_t i = 0; i < config.nStates; ++i) {
        posterior(i) = likelihood(i) * nextPrior(i);
    }
    if (posterior.sum() <= 0.0) {
        throw BeliefUpdateError("The model gives this observation no probability");
    }

    // Normalize
    prior = nextPrior;
    currentBeliefs = normalizeVector(posterior);
    // Unless an action is taken, the next observation is about the same state.
    nextPrior = currentBeliefs;
    lastObservation = observation;
    return currentBeliefs;
}

FreeEnergy ActiveInferenceAgent::calculateExpectedFreeEnergy(int action) const {
    FreeEnergy fe;
    SimpleVector predictedBeliefs = predictBeliefs(action);

    // Calculate pragmatic value (expected utility)
    fe.pragmatic = calculatePragmaticValue(predictedBeliefs);

    // Calculate epistemic value (information gain)
    fe.epistemic = calculateEpistemicValue(predictedBeliefs);

    // Risk + ambiguity, rearranged
    fe.expected = -(fe.pragmatic + fe.epistemic);

    return fe;
}

int ActiveInferenceAgent::selectAction() {
    int bestAction = 0;
    double minEFE = std::numeric_limits<double>::max();

    for (int action = 0; action < config.nActions; ++action) {
        FreeEnergy fe = calculateExpectedFreeEnergy(action);
        if (fe.expected < minEFE) {
            minEFE = fe.expected;
            bestAction = action;
        }
    }

    return bestAction;
}

int ActiveInferenceAgent::step(int observation) {
    updateBeliefs(observation);
    int action = selectAction();
    nextPrior = predictBeliefs(action);  // the state after the action
    recordHistory(action, observation);
    return action;
}

SimpleVector ActiveInferenceAgent::getObservationLikelihood(int observation) const {
    SimpleVector likelihood(config.nStates);
    for (size_t i = 0; i < config.nStates; ++i) {
        likelihood(i) = A(observation, i);
    }
    return likelihood;
}

SimpleVector ActiveInferenceAgent::predictBeliefs(int action) const {
    SimpleVector predicted(config.nStates, 0.0);

    for (size_t s_next = 0; s_next < config.nStates; ++s_next) {
        for (size_t s = 0; s < config.nStates; ++s) {
            predicted(s_next) += B[action](s_next, s) * currentBeliefs(s);
        }
    }

    return predicted;
}

double ActiveInferenceAgent::calculatePragmaticValue(const SimpleVector& predictedBeliefs) const {
    // E_q(o|a)[ln p(o)], with ln p(o) = ln softmax(C)
    double norm = 0.0;
    for (size_t i = 0; i < C.size(); ++i) norm += std::exp(C(i));

    double pragmatic = 0.0;
    for (size_t i = 0; i < C.size(); ++i) {
        double expectedObs = 0.0;
        for (size_t j = 0; j < predictedBeliefs.size(); ++j) {
            expectedObs += A(i, j) * predictedBeliefs(j);
        }
        pragmatic += expectedObs * (C(i) - std::log(norm));
    }
    return pragmatic;
}

double ActiveInferenceAgent::calculateEpistemicValue(const SimpleVector& predictedBeliefs) const {
    // Expected information gain about the state: H[q(o|a)] - E_q(s'|a)[H[P(o|s')]]
    double epistemic = 0.0;
    for (size_t i = 0; i < A.numRows(); ++i) {
        double expectedObs = 0.0;
        for (size_t j = 0; j < predictedBeliefs.size(); ++j) {
            const double likelihood = A(i, j);
            expectedObs += likelihood * predictedBeliefs(j);
            if (likelihood > 0.0) {
                epistemic += predictedBeliefs(j) * likelihood * std::log(likelihood);
            }
        }
        if (expectedObs > 0.0) epistemic -= expectedObs * std::log(expectedObs);
    }
    return epistemic;
}

double ActiveInferenceAgent::calculateEntropy(const SimpleVector& beliefs) const {
    double entropy = 0.0;
    for (size_t i = 0; i < beliefs.size(); ++i) {
        if (beliefs(i) > 0.0) {
            entropy -= beliefs(i) * std::log(beliefs(i));
        }
    }
    return entropy;
}

double ActiveInferenceAgent::calculateVariationalFreeEnergy() const {
    if (lastObservation < 0) {
        throw ActiveInferenceError("Variational free energy needs an observation");
    }

    double fe = 0.0;
    for (size_t i = 0; i < currentBeliefs.size(); ++i) {
        const double q = currentBeliefs(i);
        if (q > 0.0) {
            fe += q * (std::log(q) - std::log(prior(i)) - std::log(A(lastObservation, i)));
        }
    }
    return fe;
}

void ActiveInferenceAgent::setGenerativeModel(const SimpleMatrix& a,
                                              const std::vector<SimpleMatrix>& b,
                                              const SimpleVector& c, const SimpleVector& d) {
    const size_t states = config.nStates;
    const size_t observations = config.nObservations;
    bool fits = a.numRows() == observations && a.numCols() == states &&
                b.size() == static_cast<size_t>(config.nActions) &&
                c.size() == observations && d.size() == states;
    for (const auto& matrix : b) {
        fits = fits && matrix.numRows() == states && matrix.numCols() == states;
    }
    if (!fits) {
        throw std::invalid_argument("The generative model does not match the configuration");
    }

    A = a;
    B = b;
    C = c;
    D = d;
    initializeBeliefState();
    history.clear();
}

void ActiveInferenceAgent::reset() {
    initializeGenerativeModel();
    initializeBeliefState();
    history.clear();
}

void ActiveInferenceAgent::log(const std::string& message) const {
    if (config.verbose) {
        std::cout << "[LOG] " << message << std::endl;
    }
}

void ActiveInferenceAgent::recordHistory(int action, int observation) {
    history.beliefs.push_back(currentBeliefs);
    history.actions.push_back(action);
    history.observations.push_back(observation);
    history.freeEnergy.push_back(calculateVariationalFreeEnergy());
    history.timestamps.push_back(std::chrono::system_clock::now());
}

std::string ActiveInferenceAgent::getStatisticsString() const {
    std::stringstream ss;
    ss << "Active Inference Agent Statistics:\n";
    ss << "States: " << config.nStates << "\n";
    ss << "Observations: " << config.nObservations << "\n";
    ss << "Actions: " << config.nActions << "\n";
    ss << "Total steps: " << history.size() << "\n";

    if (!history.beliefs.empty()) {
        ss << "Final beliefs: [";
        for (size_t i = 0; i < currentBeliefs.size(); ++i) {
            ss << std::fixed << std::setprecision(3) << currentBeliefs(i);
            if (i < currentBeliefs.size() - 1) ss << ", ";
        }
        ss << "]\n";
    }

    return ss.str();
}

// End of implementation
