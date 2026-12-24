# Active Inference Implementation in Crystal
#
# Perception minimizes variational free energy and planning minimizes expected
# free energy, as defined in ../FREE_ENERGY.md.

class ActiveInferenceAgent
  property beliefs : Array(Float64)
  property prior : Array(Float64)
  # P(o|s), indexed [observation][state]
  property a_matrix : Array(Array(Float64))
  # Per action: probability of staying, and of moving to the next state
  property b_matrix : Array(Array(Float64))
  # Log preferences over observations
  property c_vector : Array(Float64)

  def initialize
    @beliefs = [0.25, 0.25, 0.25, 0.25]
    @prior = [0.25, 0.25, 0.25, 0.25]
    @a_matrix = [
      [0.8, 0.1, 0.1, 0.3],
      [0.1, 0.8, 0.1, 0.4],
      [0.1, 0.1, 0.8, 0.3],
    ]
    @b_matrix = [
      [0.9, 0.1],
      [0.1, 0.9],
    ]
    @c_vector = [0.0, 0.5, 0.0]
  end

  # Exact posterior q(s) proportional to P(o|s) p(s)
  def update_beliefs(observation : Int32)
    joint = @a_matrix[observation - 1].zip(@prior).map { |l, p| l * p }
    total = joint.sum
    @beliefs = joint.map { |p| p / total }
  end

  # Perception: F = E_q[ln q(s) - ln p(s) - ln P(o|s)]
  def calculate_variational_free_energy(observation : Int32) : Float64
    vfe = 0.0
    @beliefs.each_with_index do |q, s|
      next unless q > 0
      vfe += q * (Math.log(q) - Math.log(@prior[s]) - Math.log(@a_matrix[observation - 1][s]))
    end
    vfe
  end

  # q(s'|a)
  def predict_beliefs(action : Int32) : Array(Float64)
    stay, advance = @b_matrix[action - 1]
    # Index -1 wraps round to the last state.
    Array.new(@beliefs.size) { |s| stay * @beliefs[s] + advance * @beliefs[s - 1] }
  end

  # Planning: G(a) = KL[q(o|a) || p(o)] + E_q(s'|a)[H[P(o|s')]]
  def calculate_expected_free_energy(action : Int32) : Float64
    predicted = predict_beliefs(action)
    log_norm = Math.log(@c_vector.map { |c| Math.exp(c) }.sum)
    risk = 0.0
    ambiguity = 0.0
    @a_matrix.each_with_index do |row, o|
      q_o = 0.0
      row.each_with_index do |likelihood, s|
        q_o += likelihood * predicted[s]
        ambiguity -= predicted[s] * likelihood * Math.log(likelihood)
      end
      risk += q_o * (Math.log(q_o) - (@c_vector[o] - log_norm))
    end
    risk + ambiguity
  end

  # One perception-action cycle; the predicted beliefs become the next prior.
  def step(observation : Int32)
    update_beliefs(observation)
    vfe = calculate_variational_free_energy(observation)
    efe = (1..@b_matrix.size).map { |action| calculate_expected_free_energy(action) }
    action = efe.index(efe.min).not_nil! + 1
    @prior = predict_beliefs(action)
    {vfe, efe, action}
  end
end

def format_list(values : Array(Float64)) : String
  "[#{values.map { |v| "%.4f" % v }.join(", ")}]"
end

# Demo
agent = ActiveInferenceAgent.new
puts "Crystal Active Inference Demo"

[1, 2, 3, 1, 2].each_with_index do |observation, i|
  vfe, efe, action = agent.step(observation)
  puts "Cycle #{i + 1}: Observation=#{observation}, VFE=#{"%.4f" % vfe}, " \
       "EFE=#{format_list(efe)}, Action=#{action}, Beliefs=#{format_list(agent.beliefs)}"
end
