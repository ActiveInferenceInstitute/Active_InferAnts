-- Active Inference Implementation in Lua
--
-- Perception minimizes variational free energy and planning minimizes expected
-- free energy, as defined in ../FREE_ENERGY.md.

local ActiveInference = {}
ActiveInference.__index = ActiveInference

function ActiveInference:new()
    local agent = {
        num_states = 4,
        num_observations = 3,
        num_actions = 2,
        beliefs = {0.25, 0.25, 0.25, 0.25},
        prior = {0.25, 0.25, 0.25, 0.25},
        -- P(o|s), indexed [observation][state]
        a_matrix = {
            {0.8, 0.1, 0.1, 0.3},
            {0.1, 0.8, 0.1, 0.4},
            {0.1, 0.1, 0.8, 0.3}
        },
        -- Per action: probability of staying, and of moving to the next state
        b_matrix = {
            {0.9, 0.1},
            {0.1, 0.9}
        },
        -- Log preferences over observations
        c_vector = {0.0, 0.5, 0.0}
    }
    setmetatable(agent, self)
    return agent
end

-- Exact posterior q(s) proportional to P(o|s) p(s)
function ActiveInference:update_beliefs(observation)
    local likelihood = self.a_matrix[observation]
    local total = 0
    for s = 1, self.num_states do
        self.beliefs[s] = likelihood[s] * self.prior[s]
        total = total + self.beliefs[s]
    end
    for s = 1, self.num_states do
        self.beliefs[s] = self.beliefs[s] / total
    end
end

-- Perception: F = E_q[ln q(s) - ln p(s) - ln P(o|s)]
function ActiveInference:calculate_variational_free_energy(observation)
    local vfe = 0
    for s, q in ipairs(self.beliefs) do
        if q > 0 then
            vfe = vfe + q * (math.log(q) - math.log(self.prior[s])
                - math.log(self.a_matrix[observation][s]))
        end
    end
    return vfe
end

-- q(s'|a)
function ActiveInference:predict_beliefs(action)
    local stay, advance = self.b_matrix[action][1], self.b_matrix[action][2]
    local predicted = {}
    for s = 1, self.num_states do
        local previous = (s - 2) % self.num_states + 1
        predicted[s] = stay * self.beliefs[s] + advance * self.beliefs[previous]
    end
    return predicted
end

-- Planning: G(a) = KL[q(o|a) || p(o)] + E_q(s'|a)[H[P(o|s')]]
function ActiveInference:calculate_expected_free_energy(action)
    local predicted = self:predict_beliefs(action)
    local norm = 0
    for o = 1, self.num_observations do
        norm = norm + math.exp(self.c_vector[o])
    end
    local risk, ambiguity = 0, 0
    for o = 1, self.num_observations do
        local q_o = 0
        for s = 1, self.num_states do
            local likelihood = self.a_matrix[o][s]
            q_o = q_o + likelihood * predicted[s]
            ambiguity = ambiguity - predicted[s] * likelihood * math.log(likelihood)
        end
        risk = risk + q_o * (math.log(q_o) - (self.c_vector[o] - math.log(norm)))
    end
    return risk + ambiguity
end

function ActiveInference:select_action()
    local efe = {}
    local best_action = 1
    for action = 1, self.num_actions do
        efe[action] = self:calculate_expected_free_energy(action)
        if efe[action] < efe[best_action] then
            best_action = action
        end
    end
    return best_action, efe
end

-- One perception-action cycle; the predicted beliefs become the next prior.
function ActiveInference:step(observation)
    self:update_beliefs(observation)
    local vfe = self:calculate_variational_free_energy(observation)
    local action, efe = self:select_action()
    self.prior = self:predict_beliefs(action)
    return vfe, efe, action
end

local function format_list(values)
    local parts = {}
    for i, v in ipairs(values) do
        parts[i] = string.format("%.4f", v)
    end
    return "[" .. table.concat(parts, ", ") .. "]"
end

-- Demo
local agent = ActiveInference:new()
print("Lua Active Inference Demo")

for cycle, observation in ipairs({1, 2, 3, 1, 2}) do
    local vfe, efe, action = agent:step(observation)
    print(string.format("Cycle %d: Observation=%d, VFE=%.4f, EFE=%s, Action=%d, Beliefs=%s",
        cycle, observation, vfe, format_list(efe), action, format_list(agent.beliefs)))
end
