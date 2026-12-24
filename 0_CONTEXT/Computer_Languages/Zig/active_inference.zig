//! Active Inference Implementation in Zig
//!
//! Perception minimizes variational free energy and planning minimizes expected
//! free energy, as defined in ../FREE_ENERGY.md.

const std = @import("std");

const num_states = 4;
const num_observations = 3;
const num_actions = 2;

const Beliefs = [num_states]f64;

const ActiveInferenceAgent = struct {
    const Self = @This();

    beliefs: Beliefs = .{ 0.25, 0.25, 0.25, 0.25 },
    prior: Beliefs = .{ 0.25, 0.25, 0.25, 0.25 },
    /// P(o|s), indexed [observation][state]
    a_matrix: [num_observations][num_states]f64 = .{
        .{ 0.8, 0.1, 0.1, 0.3 },
        .{ 0.1, 0.8, 0.1, 0.4 },
        .{ 0.1, 0.1, 0.8, 0.3 },
    },
    /// Per action: probability of staying, and of moving to the next state
    b_matrix: [num_actions][2]f64 = .{
        .{ 0.9, 0.1 },
        .{ 0.1, 0.9 },
    },
    /// Log preferences over observations
    c_vector: [num_observations]f64 = .{ 0.0, 0.5, 0.0 },

    const Result = struct { vfe: f64, efe: [num_actions]f64, action: usize };

    /// Exact posterior q(s) proportional to P(o|s) p(s)
    fn updateBeliefs(self: *Self, observation: usize) void {
        var total: f64 = 0.0;
        for (&self.beliefs, self.prior, self.a_matrix[observation - 1]) |*q, p, likelihood| {
            q.* = likelihood * p;
            total += q.*;
        }
        for (&self.beliefs) |*q| q.* /= total;
    }

    /// Perception: F = E_q[ln q(s) - ln p(s) - ln P(o|s)]
    fn calculateVariationalFreeEnergy(self: Self, observation: usize) f64 {
        var vfe: f64 = 0.0;
        for (self.beliefs, self.prior, self.a_matrix[observation - 1]) |q, p, likelihood| {
            if (q > 0.0) vfe += q * (@log(q) - @log(p) - @log(likelihood));
        }
        return vfe;
    }

    /// q(s'|a)
    fn predictBeliefs(self: Self, action: usize) Beliefs {
        const b = self.b_matrix[action - 1];
        var predicted: Beliefs = undefined;
        for (&predicted, 0..) |*p, s| {
            p.* = b[0] * self.beliefs[s] + b[1] * self.beliefs[(s + num_states - 1) % num_states];
        }
        return predicted;
    }

    /// Planning: G(a) = KL[q(o|a) || p(o)] + E_q(s'|a)[H[P(o|s')]]
    fn calculateExpectedFreeEnergy(self: Self, action: usize) f64 {
        const predicted = self.predictBeliefs(action);
        var norm: f64 = 0.0;
        for (self.c_vector) |c| norm += @exp(c);
        var risk: f64 = 0.0;
        var ambiguity: f64 = 0.0;
        for (self.a_matrix, self.c_vector) |row, c| {
            var q_o: f64 = 0.0;
            for (row, predicted) |likelihood, p| {
                q_o += likelihood * p;
                ambiguity -= p * likelihood * @log(likelihood);
            }
            risk += q_o * (@log(q_o) - (c - @log(norm)));
        }
        return risk + ambiguity;
    }

    /// One perception-action cycle; the predicted beliefs become the next prior.
    fn step(self: *Self, observation: usize) Result {
        self.updateBeliefs(observation);
        var result = Result{
            .vfe = self.calculateVariationalFreeEnergy(observation),
            .efe = undefined,
            .action = 1,
        };
        for (&result.efe, 1..) |*efe, action| {
            efe.* = self.calculateExpectedFreeEnergy(action);
            if (efe.* < result.efe[result.action - 1]) result.action = action;
        }
        self.prior = self.predictBeliefs(result.action);
        return result;
    }
};

fn printList(values: []const f64) void {
    std.debug.print("[", .{});
    for (values, 0..) |value, i| {
        if (i > 0) std.debug.print(", ", .{});
        std.debug.print("{d:.4}", .{value});
    }
    std.debug.print("]", .{});
}

pub fn main() void {
    std.debug.print("Zig Active Inference Demo\n", .{});

    var agent = ActiveInferenceAgent{};
    const observations = [_]usize{ 1, 2, 3, 1, 2 };
    for (observations, 1..) |observation, cycle| {
        const result = agent.step(observation);
        std.debug.print("Cycle {d}: Observation={d}, VFE={d:.4}, EFE=", .{ cycle, observation, result.vfe });
        printList(&result.efe);
        std.debug.print(", Action={d}, Beliefs=", .{result.action});
        printList(&agent.beliefs);
        std.debug.print("\n", .{});
    }
}
