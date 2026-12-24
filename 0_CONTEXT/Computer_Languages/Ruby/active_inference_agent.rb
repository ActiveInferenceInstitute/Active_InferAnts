#!/usr/bin/env ruby

# Active Inference Implementation in Ruby
# =====================================
#
# Perception minimizes variational free energy and planning minimizes expected
# free energy, as defined in ../FREE_ENERGY.md.

require 'matrix'

class ActiveInferenceAgent
  attr_reader :n_states, :n_observations, :n_actions, :precision, :learning_rate
  attr_reader :beliefs, :belief_history, :action_history, :observation_history, :free_energy_history

  def initialize(n_states: 4, n_observations: 3, n_actions: 2, precision: 1.0, learning_rate: 0.1)
    @n_states = n_states
    @n_observations = n_observations
    @n_actions = n_actions
    @precision = precision
    @learning_rate = learning_rate

    # Initialize generative model
    initialize_generative_model

    # Initialize beliefs to prior
    reset_beliefs
    @belief_history = [@beliefs.clone]
    @action_history = []
    @observation_history = []
    @free_energy_history = []
  end

  # Replace the generative model and return to its prior. The model is indexed
  # a[observation][state] and b[action][state][next state]; c holds log preferences.
  def set_generative_model(a:, b:, c:, d:)
    @a_matrix = a
    @b_matrix = b
    @c_vector = c
    @d_vector = d
    reset_beliefs
  end

  def reset_beliefs
    @beliefs = @d_vector.clone
    @prior = @d_vector.clone        # prior used by the latest belief update
    @next_prior = @d_vector.clone   # prior for the next belief update
    @last_observation = nil
  end

  def initialize_generative_model
    # Initialize A matrix (observation likelihood) - P(o|s)
    @a_matrix = Array.new(@n_observations) do |o|
      Array.new(@n_states) do |s|
        # Diagonal structure with some noise
        if (s % @n_observations) == o
          0.8  # High probability for matching observation
        else
          0.2 / (@n_observations - 1)  # Low probability for others
        end
      end
    end

    # Initialize B matrix (state transitions) - P(s'|s,a)
    @b_matrix = Array.new(@n_actions) do |a|
      Array.new(@n_states) do |s|
        Array.new(@n_states) do |s_next|
          # Action-specific transition patterns
          if s_next == ((s + a + 1) % @n_states)
            0.7  # Likely to move forward by action amount
          elsif s_next == s
            0.2  # Some probability of staying
          else
            0.1 / (@n_states - 2)  # Low probability for others
          end
        end
      end
    end

    # Initialize C vector - log preferences, up to a constant: higher is preferred
    @c_vector = Array.new(@n_observations) { |o| o == 0 ? 0.5 : 0.0 }

    # Initialize D vector (prior beliefs) - P(s)
    @d_vector = Array.new(@n_states) { 1.0 / @n_states }  # Uniform prior
  end

  # Update beliefs using Bayesian inference
  def update_beliefs(observation)
    # Get likelihood for this observation
    likelihood = @a_matrix[observation]

    # Compute posterior: P(s|o) ∝ P(o|s) * P(s)
    posterior = likelihood.zip(@next_prior).map { |l, p| l * p }

    # Normalize
    total = posterior.sum
    raise ArgumentError, 'The model gives this observation no probability' unless total > 0

    @prior = @next_prior
    @beliefs = posterior.map { |p| p / total }
    # Unless an action is taken, the next observation is about the same state.
    @next_prior = @beliefs
    @last_observation = observation

    # Store in history
    @belief_history << @beliefs.clone
    @observation_history << observation
  end

  # Select action by minimizing expected free energy
  def select_action
    min_efe = Float::INFINITY
    best_action = 0

    @n_actions.times do |action|
      efe = calculate_expected_free_energy(action)

      if efe < min_efe
        min_efe = efe
        best_action = action
      end
    end

    @action_history << best_action
    best_action
  end

  # Predict beliefs after taking an action
  def predict_beliefs(action)
    predicted_beliefs = Array.new(@n_states, 0.0)

    @n_states.times do |s_next|
      @n_states.times do |s|
        predicted_beliefs[s_next] += @b_matrix[action][s][s_next] * @beliefs[s]
      end
    end

    predicted_beliefs
  end

  # Planning: G(a) = KL[q(o|a) || p(o)] + E_q(s'|a)[H[P(o|s')]] (risk + ambiguity)
  def calculate_expected_free_energy(action)
    predicted_beliefs = predict_beliefs(action)
    log_norm = Math.log(@c_vector.sum { |c| Math.exp(c) })

    @a_matrix.zip(@c_vector).sum do |row, preference|
      q_o = row.zip(predicted_beliefs).sum { |l, p| l * p }
      risk = q_o > 0 ? q_o * (Math.log(q_o) - (preference - log_norm)) : 0.0
      ambiguity = row.zip(predicted_beliefs).sum { |l, p| l > 0 ? -p * l * Math.log(l) : 0.0 }
      risk + ambiguity
    end
  end

  # Perception: F = E_q[ln q(s) - ln p(s) - ln P(o|s)] for the latest observation
  def calculate_variational_free_energy
    raise 'Variational free energy needs an observation' if @last_observation.nil?

    @beliefs.zip(@prior, @a_matrix[@last_observation]).sum do |q, p, l|
      q > 0 ? q * (Math.log(q) - Math.log(p) - Math.log(l)) : 0.0
    end
  end

  # Execute one perception-action cycle
  def step(observation)
    update_beliefs(observation)
    action = select_action
    @free_energy_history << calculate_variational_free_energy
    @next_prior = predict_beliefs(action)  # the state after the action
    action
  end

  # Learn from experience
  def learn(observation, action, next_observation)
    # Simple learning: reinforce the most likely state
    max_state = @beliefs.each_with_index.max[1]

    # Update A matrix
    @a_matrix[observation][max_state] += @learning_rate

    # Renormalize P(o|s) over the observations of that state
    column_sum = @a_matrix.sum { |row| row[max_state] }
    @a_matrix.each { |row| row[max_state] /= column_sum }
  end

  # Calculate belief entropy
  def calculate_belief_entropy
    entropy = 0.0
    @n_states.times do |s|
      if @beliefs[s] > 0
        entropy -= @beliefs[s] * Math.log(@beliefs[s])
      end
    end
    entropy
  end

  # Print agent statistics
  def print_statistics
    puts "Active Inference Agent Statistics:"
    puts "====================================="
    puts "States: #{@n_states}, Observations: #{@n_observations}, Actions: #{@n_actions}"
    puts "Precision: #{format('%.2f', @precision)}, Learning Rate: #{format('%.2f', @learning_rate)}"

    if !@action_history.empty?
      puts "Total steps: #{@action_history.length}"
      print "Final beliefs: ["
      @n_states.times do |s|
        print format('%.3f', @beliefs[s])
        print ', ' if s < @n_states - 1
      end
      puts ']'

      if !@free_energy_history.empty?
        puts "Final free energy: #{format('%.4f', @free_energy_history.last)}"
      end

      entropy = calculate_belief_entropy
      puts "Belief entropy: #{format('%.4f', entropy)}"
    else
      puts "No steps taken yet."
    end
  end

  # Get comprehensive statistics
  def get_statistics
    stats = {
      n_states: @n_states,
      n_observations: @n_observations,
      n_actions: @n_actions,
      precision: @precision,
      learning_rate: @learning_rate,
      current_beliefs: @beliefs.clone,
      total_steps: @action_history.length,
      belief_history_length: @belief_history.length
    }

    if !@free_energy_history.empty?
      stats[:final_free_energy] = @free_energy_history.last
      stats[:free_energy_history] = @free_energy_history.clone
    end

    if !@action_history.empty?
      stats[:action_history] = @action_history.clone
      stats[:observation_history] = @observation_history.clone
    end

    stats[:belief_entropy] = calculate_belief_entropy
    stats
  end

  # Get current beliefs
  def get_beliefs
    @beliefs.clone
  end
end

# The model of ../FREE_ENERGY.md. Observations and actions are printed counting from 1.
class ReferenceCheck
  def self.run
    agent = ActiveInferenceAgent.new(n_states: 4, n_observations: 3, n_actions: 2)
    transitions = [0.9, 0.1].map do |stay|
      Array.new(4) do |s|
        row = Array.new(4, 0.0)
        row[s] = stay
        row[(s + 1) % 4] = 1 - stay
        row
      end
    end
    agent.set_generative_model(
      a: [[0.8, 0.1, 0.1, 0.3], [0.1, 0.8, 0.1, 0.4], [0.1, 0.1, 0.8, 0.3]],
      b: transitions, c: [0.0, 0.5, 0.0], d: [0.25] * 4
    )

    puts 'Reference check (see FREE_ENERGY.md):'
    [1, 2, 3, 1, 2].each.with_index(1) do |observation, cycle|
      action = agent.step(observation - 1)
      efe = Array.new(2) { |a| agent.calculate_expected_free_energy(a) }
      puts "Cycle #{cycle}: Observation=#{observation}, " \
           "VFE=#{format('%.4f', agent.calculate_variational_free_energy)}, " \
           "EFE=#{format_list(efe)}, Action=#{action + 1}, Beliefs=#{format_list(agent.beliefs)}"
    end
    puts
  end

  def self.format_list(values)
    "[#{values.map { |v| format('%.4f', v) }.join(', ')}]"
  end
end

# Demonstration class
class ActiveInferenceDemo
  def self.run
    puts "🧠 Active Inference Ruby Implementation"
    puts "======================================"
    puts

    # Create agent
    n_states = 3
    n_observations = 3
    n_actions = 2

    puts "Creating agent with #{n_states} states, #{n_observations} observations, #{n_actions} actions..."
    puts

    agent = ActiveInferenceAgent.new(
      n_states: n_states,
      n_observations: n_observations,
      n_actions: n_actions,
      precision: 1.0,
      learning_rate: 0.1
    )

    # Print initial beliefs
    puts "Initial beliefs: [#{agent.get_beliefs.map { |b| format('%.3f', b) }.join(', ')}]"
    puts

    # Run simulation
    n_steps = 10
    puts "Running simulation for #{n_steps} steps..."
    puts

    n_steps.times do |step|
      # Generate random observation
      observation = rand(n_observations)

      puts "Step #{step + 1}:"
      puts "  Observation: #{observation}"

      # Execute perception-action cycle
      action = agent.step(observation)

      puts "  Selected action: #{action}"

      # Print current beliefs
      current_beliefs = agent.get_beliefs
      puts "  Updated beliefs: [#{current_beliefs.map { |b| format('%.3f', b) }.join(', ')}]"

      # Print free energy
      stats = agent.get_statistics
      if stats.key?(:final_free_energy)
        puts "  Free energy: #{format('%.4f', stats[:final_free_energy])}"
      end

      puts
    end

    # Print final statistics
    puts
    agent.print_statistics

    puts
    puts "✅ Ruby Active Inference simulation completed!"
  end

  def self.run_multi_agent_demo
    puts
    puts "🐜 Multi-Agent Ruby Demo"
    puts "========================"
    puts

    n_agents = 3
    agents = []

    # Create multiple agents
    n_agents.times do |i|
      agents << ActiveInferenceAgent.new(
        n_states: 3,
        n_observations: 3,
        n_actions: 2,
        precision: 1.0,
        learning_rate: 0.1
      )
    end

    # Run multi-agent simulation
    5.times do |step|
      puts "Multi-agent Step #{step + 1}:"

      agents.each_with_index do |agent, i|
        observation = rand(3)
        action = agent.step(observation)

        beliefs = agent.get_beliefs
        max_belief = beliefs.max

        puts "  Agent #{i + 1}: Obs=#{observation}, Action=#{action}, " +
             "Best Belief=#{format('%.3f', max_belief)}"
      end
      puts
    end

    puts "✅ Multi-agent simulation completed!"
  end
end

# Learning demonstration
class LearningDemo
  def self.run
    puts
    puts "🎓 Active Inference Learning Demo"
    puts "================================"
    puts

    agent = ActiveInferenceAgent.new(
      n_states: 4,
      n_observations: 3,
      n_actions: 2,
      precision: 1.0,
      learning_rate: 0.2
    )

    puts "Initial A-matrix (observation model):"
    agent.instance_variable_get(:@a_matrix).each_with_index do |row, o|
      puts "  O#{o}: [#{row.map { |p| format('%.2f', p) }.join(', ')}]"
    end
    puts

    # Learning loop
    20.times do |trial|
      # Generate observation
      observation = rand(3)

      # Step through environment
      action = agent.step(observation)

      # Generate next observation based on action
      next_observation = (observation + action + rand(2)) % 3

      # Learn from experience
      agent.learn(observation, action, next_observation)
    end

    puts "After learning:"
    agent.instance_variable_get(:@a_matrix).each_with_index do |row, o|
      puts "  O#{o}: [#{row.map { |p| format('%.2f', p) }.join(', ')}]"
    end

    puts
    agent.print_statistics

    puts
    puts "✅ Learning demonstration completed!"
  end
end

# Run demos if this file is executed directly
if __FILE__ == $0
  ReferenceCheck.run
  ActiveInferenceDemo.run
  ActiveInferenceDemo.run_multi_agent_demo
  LearningDemo.run
end
