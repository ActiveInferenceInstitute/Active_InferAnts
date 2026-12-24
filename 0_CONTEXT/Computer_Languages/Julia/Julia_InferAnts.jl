# Active inference ants in Julia.
#
# Perception minimizes variational free energy and planning minimizes expected free
# energy, as defined in ../FREE_ENERGY.md. Only the standard library is needed.

using Printf, Random

"""
A discrete generative model.

- `A`: likelihood P(o|s), indexed `[observation, state]`
- `B`: transitions P(s'|s,a), indexed `[next state, state, action]`
- `C`: log preferences over observations, up to a constant
- `D`: prior over the first state
"""
struct GenerativeModel
    A::Matrix{Float64}
    B::Array{Float64,3}
    C::Vector{Float64}
    D::Vector{Float64}
end

mutable struct ActiveInferenceAgent
    model::GenerativeModel
    beliefs::Vector{Float64}
    prior::Vector{Float64}       # prior used by the latest belief update
    next_prior::Vector{Float64}  # prior for the next belief update
end

ActiveInferenceAgent(model::GenerativeModel) =
    ActiveInferenceAgent(model, model.D, model.D, model.D)

xlogx(x) = x > 0 ? x * log(x) : 0.0

"""
Set the exact posterior, q(s) = P(s|o) ∝ P(o|s) p(s).
"""
function update_beliefs!(agent::ActiveInferenceAgent, observation::Int)
    joint = agent.model.A[observation, :] .* agent.next_prior
    evidence = sum(joint)
    evidence > 0 || error("The model gives observation $observation no probability")
    agent.prior = agent.next_prior
    agent.beliefs = joint ./ evidence
    # Unless an action is taken, the next observation is about the same state.
    agent.next_prior = agent.beliefs
    return agent.beliefs
end

"""
Perception: F = E_q[ln q(s) - ln p(s) - ln P(o|s)] for the observation that the
beliefs were updated on.
"""
function variational_free_energy(agent::ActiveInferenceAgent, observation::Int)
    q = agent.beliefs
    likelihood = agent.model.A[observation, :]
    return sum(q[s] * (log(q[s]) - log(agent.prior[s]) - log(likelihood[s]))
               for s in eachindex(q) if q[s] > 0)
end

"""
Predicted beliefs after an action, q(s'|a).
"""
predict_beliefs(agent::ActiveInferenceAgent, action::Int) =
    agent.model.B[:, :, action] * agent.beliefs

"""
Planning: G(a) = KL[q(o|a) || p(o)] + E_q(s'|a)[H[P(o|s')]], risk plus ambiguity.
"""
function expected_free_energy(agent::ActiveInferenceAgent, action::Int)
    (; A, C) = agent.model
    predicted = predict_beliefs(agent, action)
    observed = A * predicted
    log_preferences = C .- log(sum(exp, C))
    risk = sum(xlogx, observed) - sum(observed .* log_preferences)
    ambiguity = -sum(xlogx.(A) * predicted)
    return risk + ambiguity
end

"""
One perception-action cycle. The predicted beliefs become the next prior.
"""
function step!(agent::ActiveInferenceAgent, observation::Int)
    update_beliefs!(agent, observation)
    vfe = variational_free_energy(agent, observation)
    efe = [expected_free_energy(agent, a) for a in axes(agent.model.B, 3)]
    action = argmin(efe)
    agent.next_prior = predict_beliefs(agent, action)
    return (; vfe, efe, action)
end

format_list(values) = "[" * join((@sprintf("%.4f", v) for v in values), ", ") * "]"

"""
Run the agent on the model of ../FREE_ENERGY.md: the first action mostly stays in a
state and the second mostly moves to the next one.
"""
function run_reference_check()
    B = zeros(4, 4, 2)
    for (action, stay) in enumerate((0.9, 0.1)), s in 1:4
        B[s, s, action] = stay
        B[mod1(s + 1, 4), s, action] = 1 - stay
    end
    model = GenerativeModel(
        [0.8 0.1 0.1 0.3; 0.1 0.8 0.1 0.4; 0.1 0.1 0.8 0.3], B, [0.0, 0.5, 0.0], fill(0.25, 4))
    agent = ActiveInferenceAgent(model)

    println("Reference check (see FREE_ENERGY.md):")
    for (cycle, observation) in enumerate((1, 2, 3, 1, 2))
        (; vfe, efe, action) = step!(agent, observation)
        @printf("Cycle %d: Observation=%d, VFE=%.4f, EFE=%s, Action=%d, Beliefs=%s\n",
                cycle, observation, vfe, format_list(efe), action, format_list(agent.beliefs))
    end
end

"""
Nestmates wander along a line of cells from the nest to the food. Each one sees the
cell it is in, with some error, and prefers to see the food.
"""
function run_ant_colony(; steps::Int=20, num_agents::Int=5, cells::Int=6, seed::Int=42)
    rng = MersenneTwister(seed)
    A = [s == o ? 0.8 : 0.2 / (cells - 1) for o in 1:cells, s in 1:cells]
    B = zeros(cells, cells, 3)  # back, stay, forward; a move succeeds 9 times in 10
    for (action, move) in enumerate((-1, 0, 1)), s in 1:cells
        B[clamp(s + move, 1, cells), s, action] += 0.9
        B[s, s, action] += 0.1
    end
    model = GenerativeModel(A, B, collect(range(0, 3; length=cells)), fill(1 / cells, cells))

    println("\nAnt colony: $num_agents ants, $cells cells from nest (1) to food ($cells)")
    agents = [ActiveInferenceAgent(model) for _ in 1:num_agents]
    positions = ones(Int, num_agents)
    draw(p) = something(findfirst(cumsum(p) .>= rand(rng)), length(p))
    for step in 1:steps
        total = 0.0
        for (i, agent) in enumerate(agents)
            result = step!(agent, draw(A[:, positions[i]]))
            positions[i] = draw(B[:, positions[i], result.action])
            total += result.vfe
        end
        step % 5 == 0 && @printf("Step %d: positions=%s, average variational free energy=%.3f\n",
                                 step, positions, total / num_agents)
    end
end

if abspath(PROGRAM_FILE) == @__FILE__
    run_reference_check()
    run_ant_colony()
end
