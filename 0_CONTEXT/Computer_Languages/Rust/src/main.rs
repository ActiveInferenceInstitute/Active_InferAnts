//! # Active Inference Implementation in Rust
//!
//! High-performance, memory-safe implementation of active inference algorithms
//! using Rust's ownership system and zero-cost abstractions.

use ndarray::prelude::*;
use ndarray_rand::RandomExt;
use rand::distributions::Uniform;
use std::error::Error;
use std::fmt;

// Custom error type for the active inference agent
#[derive(thiserror::Error, Debug)]
pub enum AgentError {
    #[error("Invalid probability distribution: sum = {sum}")]
    InvalidProbability { sum: f64 },
    #[error("Numerical computation error: {message}")]
    NumericalError { message: String },
    #[error("Dimension mismatch: expected {expected}, got {actual}")]
    DimensionMismatch { expected: usize, actual: usize },
}

// Result type alias for convenience
type AgentResult<T> = std::result::Result<T, AgentError>;

/// Core Active Inference Agent
#[derive(Debug, Clone)]
pub struct ActiveInferenceAgent {
    /// Current belief state probabilities
    pub beliefs: Array1<f64>,
    /// Prior p(s) used by the latest belief update
    pub prior: Array1<f64>,
    /// Prior for the next belief update
    next_prior: Array1<f64>,
    /// Observation of the latest belief update
    last_observation: Option<usize>,
    /// Generative model (A, B, C, D matrices)
    pub generative_model: GenerativeModel,
    /// Precision parameter for belief updates
    pub precision: f64,
    /// Learning rate for parameter updates
    pub learning_rate: f64,
    /// History of belief states for analysis
    pub belief_history: Vec<Array1<f64>>,
}

/// Generative model components (A, B, C, D matrices)
#[derive(Debug, Clone)]
pub struct GenerativeModel {
    /// A matrix: P(o|s), indexed [observation, state]
    pub a_matrix: Array2<f64>,
    /// B matrix: P(s'|s,a), indexed [next state, state, action]
    pub b_matrix: Array3<f64>,
    /// C vector: log preferences over observations, up to a constant
    pub c_vector: Array1<f64>,
    /// D vector: Initial state probabilities
    pub d_vector: Array1<f64>,
}

impl GenerativeModel {
    /// Create a new generative model with specified dimensions
    pub fn new(n_states: usize, n_observations: usize, n_actions: usize) -> Self {
        // Initialize with uniform distributions
        let a_matrix = Array::random((n_observations, n_states), Uniform::new(0.0, 1.0));
        let b_matrix = Array::random((n_states, n_states, n_actions), Uniform::new(0.0, 1.0));
        let c_vector = Array::random(n_observations, Uniform::new(0.0, 1.0));
        let d_vector = Array::random(n_states, Uniform::new(0.0, 1.0));

        // Normalize to ensure valid probability distributions
        let mut model = Self {
            a_matrix,
            b_matrix,
            c_vector,
            d_vector,
        };
        model.normalize();
        model
    }

    /// Normalize all probability distributions
    fn normalize(&mut self) {
        // Normalize A matrix (columns should sum to 1)
        for mut col in self.a_matrix.columns_mut() {
            let sum = col.sum();
            if sum > 0.0 {
                col /= sum;
            }
        }

        // Normalize B matrix slices (next states sum to 1 for each state and action)
        for mut next_states in self.b_matrix.lanes_mut(Axis(0)) {
            let sum = next_states.sum();
            if sum > 0.0 {
                next_states /= sum;
            }
        }

        // Normalize D vector
        let sum = self.d_vector.sum();
        if sum > 0.0 {
            self.d_vector /= sum;
        }
    }

    /// Get likelihood of observation given current beliefs
    pub fn get_likelihood(&self, observation: usize) -> Array1<f64> {
        self.a_matrix.row(observation).to_owned()
    }

    /// Get state transition probabilities for a given action
    pub fn get_transition(&self, action: usize) -> Array2<f64> {
        self.b_matrix.index_axis(Axis(2), action).to_owned()
    }
}

impl ActiveInferenceAgent {
    /// Create a new active inference agent
    pub fn new(n_states: usize, n_observations: usize, n_actions: usize) -> Self {
        Self::with_model(GenerativeModel::new(n_states, n_observations, n_actions))
    }

    /// Create an agent with a given generative model
    pub fn with_model(generative_model: GenerativeModel) -> Self {
        let beliefs = generative_model.d_vector.clone(); // Start with prior beliefs

        Self {
            beliefs: beliefs.clone(),
            prior: beliefs.clone(),
            next_prior: beliefs.clone(),
            last_observation: None,
            generative_model,
            precision: 1.0,
            learning_rate: 0.1,
            belief_history: vec![beliefs],
        }
    }

    /// Update beliefs based on new observation using Bayesian inference
    pub fn update_beliefs(&mut self, observation: usize) -> AgentResult<()> {
        let likelihood = self.generative_model.get_likelihood(observation);

        // Compute posterior: P(s|o) ∝ P(o|s) * P(s)
        let posterior = &likelihood * &self.next_prior;

        // Normalize posterior
        let sum = posterior.sum();
        if sum <= 0.0 {
            return Err(AgentError::InvalidProbability { sum });
        }

        self.beliefs = posterior / sum;
        // Unless an action is taken, the next observation is about the same state.
        self.prior = std::mem::replace(&mut self.next_prior, self.beliefs.clone());
        self.last_observation = Some(observation);
        self.belief_history.push(self.beliefs.clone());

        Ok(())
    }

    /// Select action using expected free energy minimization
    pub fn select_action(&self, n_actions: usize) -> usize {
        let mut expected_free_energies = Vec::new();

        for action in 0..n_actions {
            expected_free_energies.push(self.expected_free_energy(action));
        }

        // Select action with minimum expected free energy
        expected_free_energies
            .iter()
            .enumerate()
            .min_by(|a, b| a.1.partial_cmp(b.1).unwrap_or(std::cmp::Ordering::Equal))
            .map(|(i, _)| i)
            .unwrap_or(0)
    }

    /// Predict beliefs after an action: q(s'|a)
    pub fn predict_beliefs(&self, action: usize) -> Array1<f64> {
        self.generative_model.get_transition(action).dot(&self.beliefs)
    }

    /// One perception-action cycle; the predicted beliefs become the next prior
    pub fn step(&mut self, observation: usize, n_actions: usize) -> AgentResult<usize> {
        self.update_beliefs(observation)?;
        let action = self.select_action(n_actions);
        self.next_prior = self.predict_beliefs(action);
        Ok(action)
    }

    /// Planning: G(a) = KL[q(o|a) || p(o)] + E_q(s'|a)[H[P(o|s')]] (risk + ambiguity)
    pub fn expected_free_energy(&self, action: usize) -> f64 {
        let model = &self.generative_model;
        let predicted = self.predict_beliefs(action);
        let log_norm = model.c_vector.mapv(f64::exp).sum().ln();

        let risk: f64 = model
            .a_matrix
            .dot(&predicted)
            .iter()
            .zip(&model.c_vector)
            .filter(|(q_o, _)| **q_o > 0.0)
            .map(|(q_o, c)| q_o * (q_o.ln() - (c - log_norm)))
            .sum();
        let ambiguity = model
            .a_matrix
            .mapv(|l| if l > 0.0 { -l * l.ln() } else { 0.0 })
            .dot(&predicted)
            .sum();

        risk + ambiguity
    }

    /// Perception: F = E_q[ln q(s) - ln p(s) - ln P(o|s)] for the latest
    /// observation, or `None` before the first one
    pub fn variational_free_energy(&self) -> Option<f64> {
        let likelihood = self.generative_model.get_likelihood(self.last_observation?);
        Some(
            self.beliefs
                .iter()
                .zip(&self.prior)
                .zip(&likelihood)
                .filter(|((q, _), _)| **q > 0.0)
                .map(|((q, p), l)| q * (q.ln() - p.ln() - l.ln()))
                .sum(),
        )
    }

    /// Learn from experience (update generative model parameters)
    pub fn learn(&mut self, observation: usize, action: usize, next_observation: usize) {
        let learning_rate = self.learning_rate;
        let likelihood = self.generative_model.get_likelihood(next_observation);
        let mut next_beliefs = &likelihood * &self.predict_beliefs(action);
        let evidence = next_beliefs.sum();
        if evidence > 0.0 {
            next_beliefs /= evidence;
        }

        // Reinforce P(o|s) for the states believed when `observation` was seen
        self.generative_model
            .a_matrix
            .row_mut(observation)
            .scaled_add(learning_rate, &self.beliefs);

        // Reinforce P(s'|s,a) for the transitions believed to have happened
        for (state, &belief) in self.beliefs.iter().enumerate() {
            self.generative_model
                .b_matrix
                .slice_mut(s![.., state, action])
                .scaled_add(learning_rate * belief, &next_beliefs);
        }

        // Renormalize after learning
        self.generative_model.normalize();
    }

    /// Run a complete simulation
    pub fn run_simulation(&mut self, steps: usize, n_actions: usize) -> AgentResult<SimulationResults> {
        let mut actions = Vec::new();
        let mut observations = Vec::new();
        let mut free_energies = Vec::new();

        for step in 0..steps {
            // Generate observation based on current beliefs
            let observation = self.sample_observation()?;
            observations.push(observation);

            // Update beliefs
            self.update_beliefs(observation)?;

            // Select action
            let action = self.select_action(n_actions);
            actions.push(action);
            self.next_prior = self.predict_beliefs(action);

            // Compute variational free energy
            free_energies.extend(self.variational_free_energy());

            // Learn from experience (simplified - would need actual next observation)
            if step < steps - 1 {
                let next_observation = self.sample_observation()?;
                self.learn(observation, action, next_observation);
            }
        }

        Ok(SimulationResults {
            actions,
            observations,
            belief_history: self.belief_history.clone(),
            free_energies,
        })
    }

    /// Sample observation from current belief state
    fn sample_observation(&self) -> AgentResult<usize> {
        let probs = self.generative_model.a_matrix.dot(&self.beliefs);

        // Normalize
        let sum = probs.sum();
        if sum <= 0.0 {
            return Err(AgentError::InvalidProbability { sum });
        }
        let probs = probs / sum;

        // Sample from categorical distribution
        let mut cumsum = 0.0;
        let rand_val: f64 = rand::random();

        for (i, &prob) in probs.iter().enumerate() {
            cumsum += prob;
            if rand_val <= cumsum {
                return Ok(i);
            }
        }

        Ok(probs.len() - 1) // fallback
    }

    /// Get current entropy of belief distribution
    pub fn belief_entropy(&self) -> f64 {
        self.beliefs
            .iter()
            .filter(|&&p| p > 0.0)
            .map(|&p| -p * p.ln())
            .sum::<f64>()
    }

    /// Get simulation statistics
    pub fn get_statistics(&self) -> AgentStatistics {
        AgentStatistics {
            current_entropy: self.belief_entropy(),
            belief_history_length: self.belief_history.len(),
            max_belief: self.beliefs.fold(f64::NEG_INFINITY, |a, &b| a.max(b)),
            min_belief: self.beliefs.fold(f64::INFINITY, |a, &b| a.min(b)),
            mean_belief: self.beliefs.mean().unwrap_or(0.0),
        }
    }
}

/// Results from a simulation run
#[derive(Debug, Clone)]
pub struct SimulationResults {
    pub actions: Vec<usize>,
    pub observations: Vec<usize>,
    pub belief_history: Vec<Array1<f64>>,
    pub free_energies: Vec<f64>,
}

impl SimulationResults {
    /// Compute summary statistics
    pub fn summary(&self) -> SimulationSummary {
        let avg_free_energy = self.free_energies.iter().sum::<f64>() / self.free_energies.len() as f64;
        let action_diversity = (0..self.actions.len().max(1))
            .map(|i| if self.actions.contains(&i) { 1 } else { 0 })
            .sum::<usize>() as f64 / self.actions.len().max(1) as f64;

        SimulationSummary {
            total_steps: self.actions.len(),
            average_free_energy: avg_free_energy,
            action_diversity,
            total_observations: self.observations.len(),
        }
    }
}

/// Summary statistics for simulation results
#[derive(Debug)]
pub struct SimulationSummary {
    pub total_steps: usize,
    pub average_free_energy: f64,
    pub action_diversity: f64,
    pub total_observations: usize,
}

/// Agent statistics
#[derive(Debug)]
pub struct AgentStatistics {
    pub current_entropy: f64,
    pub belief_history_length: usize,
    pub max_belief: f64,
    pub min_belief: f64,
    pub mean_belief: f64,
}

impl fmt::Display for AgentStatistics {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(f, "Agent Statistics:\n")?;
        write!(f, "  Current Entropy: {:.4}\n", self.current_entropy)?;
        write!(f, "  Belief History Length: {}\n", self.belief_history_length)?;
        write!(f, "  Max Belief: {:.4}\n", self.max_belief)?;
        write!(f, "  Min Belief: {:.4}\n", self.min_belief)?;
        write!(f, "  Mean Belief: {:.4}\n", self.mean_belief)
    }
}

/// The model of ../FREE_ENERGY.md
fn reference_model() -> GenerativeModel {
    let mut b_matrix = Array3::zeros((4, 4, 2));
    for (action, stay) in [0.9, 0.1].into_iter().enumerate() {
        for state in 0..4 {
            b_matrix[[state, state, action]] = stay;
            b_matrix[[(state + 1) % 4, state, action]] = 1.0 - stay;
        }
    }
    GenerativeModel {
        a_matrix: array![
            [0.8, 0.1, 0.1, 0.3],
            [0.1, 0.8, 0.1, 0.4],
            [0.1, 0.1, 0.8, 0.3]
        ],
        b_matrix,
        c_vector: array![0.0, 0.5, 0.0],
        d_vector: Array1::from_elem(4, 0.25),
    }
}

/// Run the agent on the reference model. Observations and actions are printed
/// counting from 1.
fn run_reference_check() -> AgentResult<()> {
    let list = |values: &[f64]| {
        let parts: Vec<String> = values.iter().map(|v| format!("{v:.4}")).collect();
        format!("[{}]", parts.join(", "))
    };
    let mut agent = ActiveInferenceAgent::with_model(reference_model());
    println!("Reference check (see FREE_ENERGY.md):");
    for (i, observation) in [1, 2, 3, 1, 2].into_iter().enumerate() {
        let action = agent.step(observation - 1, 2)?;
        println!(
            "Cycle {}: Observation={}, VFE={:.4}, EFE={}, Action={}, Beliefs={}",
            i + 1,
            observation,
            agent.variational_free_energy().unwrap_or(f64::NAN),
            list(&[agent.expected_free_energy(0), agent.expected_free_energy(1)]),
            action + 1,
            list(&agent.beliefs.to_vec())
        );
    }
    println!();
    Ok(())
}

fn main() -> Result<(), Box<dyn Error>> {
    println!("🦀 Active Inference Simulation in Rust");
    println!("======================================");

    // Simulation parameters
    let n_states = 4;
    let n_observations = 6;
    let n_actions = 3;
    let steps = 20;

    // Create agent
    let mut agent = ActiveInferenceAgent::new(n_states, n_observations, n_actions);

    run_reference_check()?;

    println!("🚀 Starting simulation with {} steps...", steps);
    println!("📊 Initial beliefs: {:?}", agent.beliefs);

    // Run simulation
    let results = agent.run_simulation(steps, n_actions)?;

    // Display results
    println!("\n📈 Simulation Results:");
    println!("  Total steps: {}", results.actions.len());
    println!("  Actions taken: {:?}", results.actions);
    println!("  Observations: {:?}", results.observations);
    println!("  Final beliefs: {:?}", agent.beliefs);

    // Show statistics
    let stats = agent.get_statistics();
    println!("\n{}", stats);

    let summary = results.summary();
    println!("\n🎯 Simulation Summary:");
    println!("  Average Free Energy: {:.4}", summary.average_free_energy);
    println!("  Action Diversity: {:.4}", summary.action_diversity);

    println!("\n✅ Rust Active Inference simulation completed successfully!");

    Ok(())
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_agent_creation() {
        let agent = ActiveInferenceAgent::new(3, 4, 2);
        assert_eq!(agent.beliefs.len(), 3);
        assert!(agent.beliefs.sum() > 0.99); // Should be normalized
    }

    #[test]
    fn test_belief_update() {
        let mut agent = ActiveInferenceAgent::new(2, 3, 2);
        let initial_entropy = agent.belief_entropy();

        agent.update_beliefs(0).unwrap();

        // Entropy should generally decrease with new information
        // (though this is not guaranteed for all cases)
        let new_entropy = agent.belief_entropy();
        assert!(new_entropy >= 0.0);
    }

    #[test]
    fn test_simulation_run() {
        let mut agent = ActiveInferenceAgent::new(3, 4, 2);
        let results = agent.run_simulation(10, 2).unwrap();

        assert_eq!(results.actions.len(), 10);
        assert_eq!(results.observations.len(), 10);
        assert!(!results.free_energies.is_empty());
    }

    #[test]
    fn test_invalid_probability() {
        let mut agent = ActiveInferenceAgent::new(2, 2, 1);
        // This should handle edge cases gracefully
        let result = agent.update_beliefs(0);
        assert!(result.is_ok());
    }
}