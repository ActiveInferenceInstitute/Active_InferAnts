#include <stdio.h>
#include <stdlib.h>
#include <math.h>
#include <string.h>
#include <time.h>

// Active Inference Agent structure
typedef struct {
    int n_states;
    int n_observations;
    int n_actions;
    double* beliefs;           // Current beliefs P(s)
    double* initial_beliefs;   // Prior over the first state, D
    double* prior;             // Prior p(s) used by the latest belief update
    double* next_prior;        // Prior for the next belief update
    int last_observation;      // Observation of the latest update, or -1
    double** a_matrix;         // Likelihood P(o|s)
    double*** b_matrix;        // Transition P(s'|s,a)
    double* c_vector;          // Log preferences ln p(o), up to a constant
    double precision;          // Precision parameter
    double learning_rate;      // Learning rate
} ActiveInferenceAgent;

// Function prototypes
ActiveInferenceAgent* create_agent(int n_states, int n_observations, int n_actions);
void free_agent(ActiveInferenceAgent* agent);
void initialize_matrices(ActiveInferenceAgent* agent);
void update_beliefs(ActiveInferenceAgent* agent, int observation);
int select_action(ActiveInferenceAgent* agent);
void predict_beliefs(const ActiveInferenceAgent* agent, int action, double* predicted);
double calculate_expected_free_energy(const ActiveInferenceAgent* agent, int action);
int step(ActiveInferenceAgent* agent, int observation);
double calculate_variational_free_energy(const ActiveInferenceAgent* agent);
void reset_beliefs(ActiveInferenceAgent* agent);
void print_beliefs(ActiveInferenceAgent* agent);
double random_uniform();

// Create a new Active Inference Agent
ActiveInferenceAgent* create_agent(int n_states, int n_observations, int n_actions) {
    ActiveInferenceAgent* agent = (ActiveInferenceAgent*)malloc(sizeof(ActiveInferenceAgent));

    agent->n_states = n_states;
    agent->n_observations = n_observations;
    agent->n_actions = n_actions;
    agent->precision = 1.0;
    agent->learning_rate = 0.1;

    // Allocate memory for beliefs
    agent->beliefs = (double*)malloc(n_states * sizeof(double));
    agent->initial_beliefs = (double*)malloc(n_states * sizeof(double));
    agent->prior = (double*)malloc(n_states * sizeof(double));
    agent->next_prior = (double*)malloc(n_states * sizeof(double));

    // Allocate memory for matrices
    agent->a_matrix = (double**)malloc(n_observations * sizeof(double*));
    for (int i = 0; i < n_observations; i++) {
        agent->a_matrix[i] = (double*)malloc(n_states * sizeof(double));
    }

    agent->b_matrix = (double***)malloc(n_actions * sizeof(double**));
    for (int a = 0; a < n_actions; a++) {
        agent->b_matrix[a] = (double**)malloc(n_states * sizeof(double*));
        for (int s = 0; s < n_states; s++) {
            agent->b_matrix[a][s] = (double*)malloc(n_states * sizeof(double));
        }
    }

    agent->c_vector = (double*)malloc(n_observations * sizeof(double));

    initialize_matrices(agent);

    return agent;
}

// Free memory allocated for the agent
void free_agent(ActiveInferenceAgent* agent) {
    free(agent->beliefs);
    free(agent->initial_beliefs);
    free(agent->prior);
    free(agent->next_prior);

    for (int i = 0; i < agent->n_observations; i++) {
        free(agent->a_matrix[i]);
    }
    free(agent->a_matrix);

    for (int a = 0; a < agent->n_actions; a++) {
        for (int s = 0; s < agent->n_states; s++) {
            free(agent->b_matrix[a][s]);
        }
        free(agent->b_matrix[a]);
    }
    free(agent->b_matrix);

    free(agent->c_vector);
    free(agent);
}

// Initialize matrices with reasonable values
void initialize_matrices(ActiveInferenceAgent* agent) {
    // Initialize uniform prior beliefs
    double uniform_prob = 1.0 / agent->n_states;
    for (int i = 0; i < agent->n_states; i++) {
        agent->initial_beliefs[i] = uniform_prob;
    }
    reset_beliefs(agent);

    // Initialize A matrix (observation likelihood)
    // Diagonal structure with some noise
    for (int o = 0; o < agent->n_observations; o++) {
        for (int s = 0; s < agent->n_states; s++) {
            if (o == s % agent->n_observations) {
                agent->a_matrix[o][s] = 0.8;  // High probability for matching observation
            } else {
                agent->a_matrix[o][s] = 0.2 / (agent->n_observations - 1);  // Low probability for others
            }
        }
    }

    // Initialize B matrix (state transitions)
    for (int a = 0; a < agent->n_actions; a++) {
        for (int s = 0; s < agent->n_states; s++) {
            for (int s_next = 0; s_next < agent->n_states; s_next++) {
                // Action-specific transition patterns
                if (s_next == (s + a + 1) % agent->n_states) {
                    agent->b_matrix[a][s][s_next] = 0.7;  // Likely to move forward by action amount
                } else if (s_next == s) {
                    agent->b_matrix[a][s][s_next] = 0.2;  // Some probability of staying
                } else {
                    agent->b_matrix[a][s][s_next] = 0.1 / (agent->n_states - 2);  // Low probability for others
                }
            }
        }
    }

    // Initialize C vector (log preferences: higher is preferred)
    for (int o = 0; o < agent->n_observations; o++) {
        agent->c_vector[o] = (o == 0) ? 0.5 : 0.0;
    }
}

// Start again from the initial prior
void reset_beliefs(ActiveInferenceAgent* agent) {
    size_t size = agent->n_states * sizeof(double);
    memcpy(agent->beliefs, agent->initial_beliefs, size);
    memcpy(agent->prior, agent->initial_beliefs, size);
    memcpy(agent->next_prior, agent->initial_beliefs, size);
    agent->last_observation = -1;
}

// Update beliefs to the exact posterior: q(s) = P(s|o) ∝ P(o|s) p(s)
void update_beliefs(ActiveInferenceAgent* agent, int observation) {
    const double* likelihood = agent->a_matrix[observation];
    size_t size = agent->n_states * sizeof(double);
    double sum = 0.0;

    for (int s = 0; s < agent->n_states; s++) {
        sum += likelihood[s] * agent->next_prior[s];
    }
    if (sum <= 0.0) return;  // The model rules this observation out

    memcpy(agent->prior, agent->next_prior, size);
    for (int s = 0; s < agent->n_states; s++) {
        agent->beliefs[s] = likelihood[s] * agent->prior[s] / sum;
    }
    // Unless an action is taken, the next observation is about the same state.
    memcpy(agent->next_prior, agent->beliefs, size);
    agent->last_observation = observation;
}

// Predict beliefs after an action: q(s'|a)
void predict_beliefs(const ActiveInferenceAgent* agent, int action, double* predicted) {
    for (int s_next = 0; s_next < agent->n_states; s_next++) {
        predicted[s_next] = 0.0;
        for (int s = 0; s < agent->n_states; s++) {
            predicted[s_next] += agent->b_matrix[action][s][s_next] * agent->beliefs[s];
        }
    }
}

// Planning: G(a) = KL[q(o|a) || p(o)] + E_q(s'|a)[H[P(o|s')]] (risk + ambiguity)
double calculate_expected_free_energy(const ActiveInferenceAgent* agent, int action) {
    double predicted[agent->n_states];
    predict_beliefs(agent, action, predicted);

    double norm = 0.0;
    for (int o = 0; o < agent->n_observations; o++) {
        norm += exp(agent->c_vector[o]);
    }

    double risk = 0.0, ambiguity = 0.0;
    for (int o = 0; o < agent->n_observations; o++) {
        double q_o = 0.0;
        for (int s = 0; s < agent->n_states; s++) {
            double likelihood = agent->a_matrix[o][s];
            q_o += likelihood * predicted[s];
            if (likelihood > 0.0) {
                ambiguity -= predicted[s] * likelihood * log(likelihood);
            }
        }
        if (q_o > 0.0) {
            risk += q_o * (log(q_o) - (agent->c_vector[o] - log(norm)));
        }
    }
    return risk + ambiguity;
}

// Select the action with the least expected free energy
int select_action(ActiveInferenceAgent* agent) {
    int best_action = 0;
    double min_efe = INFINITY;

    for (int action = 0; action < agent->n_actions; action++) {
        double efe = calculate_expected_free_energy(agent, action);
        if (efe < min_efe) {
            min_efe = efe;
            best_action = action;
        }
    }

    return best_action;
}

// One perception-action cycle; the predicted beliefs become the next prior
int step(ActiveInferenceAgent* agent, int observation) {
    update_beliefs(agent, observation);
    int action = select_action(agent);
    predict_beliefs(agent, action, agent->next_prior);
    return action;
}

// Perception: F = E_q[ln q(s) - ln p(s) - ln P(o|s)] for the latest observation.
// NAN before the first one.
double calculate_variational_free_energy(const ActiveInferenceAgent* agent) {
    if (agent->last_observation < 0) return NAN;

    const double* likelihood = agent->a_matrix[agent->last_observation];
    double fe = 0.0;
    for (int s = 0; s < agent->n_states; s++) {
        double q = agent->beliefs[s];
        if (q > 0.0) {
            fe += q * (log(q) - log(agent->prior[s]) - log(likelihood[s]));
        }
    }
    return fe;
}

// Print current beliefs
void print_beliefs(ActiveInferenceAgent* agent) {
    printf("Beliefs: [");
    for (int i = 0; i < agent->n_states; i++) {
        printf("%.3f", agent->beliefs[i]);
        if (i < agent->n_states - 1) printf(", ");
    }
    printf("]\n");
}

// Generate random number between 0 and 1
double random_uniform() {
    return (double)rand() / RAND_MAX;
}

// Run the agent on the model of ../FREE_ENERGY.md. States, observations and
// actions are printed counting from 1.
void run_reference_check(void) {
    const double a_matrix[3][4] = {
        {0.8, 0.1, 0.1, 0.3}, {0.1, 0.8, 0.1, 0.4}, {0.1, 0.1, 0.8, 0.3}};
    const double stay[2] = {0.9, 0.1};
    const double c_vector[3] = {0.0, 0.5, 0.0};
    const int observations[5] = {1, 2, 3, 1, 2};

    ActiveInferenceAgent* agent = create_agent(4, 3, 2);
    for (int s = 0; s < 4; s++) {
        for (int o = 0; o < 3; o++) agent->a_matrix[o][s] = a_matrix[o][s];
        for (int a = 0; a < 2; a++) {
            for (int s_next = 0; s_next < 4; s_next++) agent->b_matrix[a][s][s_next] = 0.0;
            agent->b_matrix[a][s][s] = stay[a];
            agent->b_matrix[a][s][(s + 1) % 4] = 1.0 - stay[a];
        }
    }
    memcpy(agent->c_vector, c_vector, sizeof c_vector);

    printf("Reference check (see FREE_ENERGY.md):\n");
    for (int t = 0; t < 5; t++) {
        int action = step(agent, observations[t] - 1);
        const double* q = agent->beliefs;
        printf("Cycle %d: Observation=%d, VFE=%.4f, EFE=[%.4f, %.4f], Action=%d, "
               "Beliefs=[%.4f, %.4f, %.4f, %.4f]\n",
               t + 1, observations[t], calculate_variational_free_energy(agent),
               calculate_expected_free_energy(agent, 0),
               calculate_expected_free_energy(agent, 1),
               action + 1, q[0], q[1], q[2], q[3]);
    }
    printf("\n");
    free_agent(agent);
}

// Main simulation function
int main() {
    srand(time(NULL));

    printf("🧠 Active Inference C Implementation\n");
    printf("===================================\n\n");

    run_reference_check();

    // Create agent
    int n_states = 3, n_observations = 3, n_actions = 3;
    ActiveInferenceAgent* agent = create_agent(n_states, n_observations, n_actions);

    printf("Initial beliefs: ");
    print_beliefs(agent);

    // Run simulation
    for (int t = 0; t < 10; t++) {
        // Generate random observation
        int observation = rand() % n_observations;

        printf("\nStep %d:\n", t + 1);
        printf("  Observation: %d\n", observation);

        // Update beliefs and select an action
        int action = step(agent, observation);
        printf("  Updated beliefs: ");
        print_beliefs(agent);

        printf("  Selected action: %d\n", action);

        // Calculate free energy
        double fe = calculate_variational_free_energy(agent);
        printf("  Variational free energy: %.3f\n", fe);
    }

    printf("\n✅ C Active Inference simulation completed successfully!\n");

    // Clean up
    free_agent(agent);

    return 0;
}
