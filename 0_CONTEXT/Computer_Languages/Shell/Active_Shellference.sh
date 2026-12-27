#!/bin/bash

#########################################################################
# Active Inference Simulation in Shell
#
# Perception minimizes variational free energy and planning minimizes expected
# free energy, as defined in ../FREE_ENERGY.md. The shell holds the state of the
# agent and awk does the arithmetic. Lists are passed as strings of numbers.
#########################################################################

# Load configuration from script-relative path
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if ! source "${SCRIPT_DIR}/config.sh"; then
    echo "Error: Failed to source config.sh" >&2
    exit 1
fi

# BSD awk rejects literal newlines in -v assignments. Both matrices are
# whitespace-delimited, so flatten the rows without changing their order.
CONFIG_LIKELIHOOD="${CONFIG_LIKELIHOOD//$'\n'/ }"
CONFIG_TRANSITION_PROBS="${CONFIG_TRANSITION_PROBS//$'\n'/ }"

# Exact posterior: q(s) = P(o|s) p(s) / P(o).
# Arguments: prior, observation.
update_beliefs() {
    awk -v prior="$1" -v o="$2" -v likelihood="$CONFIG_LIKELIHOOD" 'BEGIN {
        n = split(prior, p); split(likelihood, A)
        for (s = 1; s <= n; s++) total += q[s] = A[(o - 1) * n + s] * p[s]
        if (total <= 0) {
            print "ERROR: the model gives observation " o " no probability" > "/dev/stderr"
            exit 1
        }
        for (s = 1; s <= n; s++) printf "%.17g%s", q[s] / total, (s < n ? " " : "\n")
    }'
}

# Perception: F = E_q[ln q(s) - ln p(s) - ln P(o|s)].
# Arguments: beliefs, prior, observation.
calculate_vfe() {
    awk -v beliefs="$1" -v prior="$2" -v o="$3" -v likelihood="$CONFIG_LIKELIHOOD" 'BEGIN {
        n = split(beliefs, q); split(prior, p); split(likelihood, A)
        for (s = 1; s <= n; s++)
            if (q[s] > 0) vfe += q[s] * (log(q[s]) - log(p[s]) - log(A[(o - 1) * n + s]))
        printf "%.17g\n", vfe
    }'
}

# Predicted beliefs after an action: q(s'|a).
# Arguments: beliefs, action number.
predict_beliefs() {
    awk -v beliefs="$1" -v a="$2" -v transitions="$CONFIG_TRANSITION_PROBS" 'BEGIN {
        n = split(beliefs, q); split(transitions, B)
        for (to = 1; to <= n; to++) {
            total = 0
            for (from = 1; from <= n; from++)
                total += q[from] * B[((a - 1) * n + from - 1) * n + to]
            printf "%.17g%s", total, (to < n ? " " : "\n")
        }
    }'
}

# Planning: G(a) = KL[q(o|a) || p(o)] + E_q(s'|a)[H[P(o|s')]], risk plus ambiguity.
# Arguments: beliefs, action number.
calculate_efe() {
    local predicted
    predicted=$(predict_beliefs "$1" "$2") || return 1
    awk -v predicted="$predicted" -v likelihood="$CONFIG_LIKELIHOOD" \
        -v preferences="$CONFIG_LOG_PREFERENCES" 'BEGIN {
        n = split(predicted, q); split(likelihood, A); m = split(preferences, C)
        for (o = 1; o <= m; o++) norm += exp(C[o])
        for (o = 1; o <= m; o++) {
            q_o = 0
            for (s = 1; s <= n; s++) {
                l = A[(o - 1) * n + s]
                q_o += l * q[s]
                if (l > 0) ambiguity -= q[s] * l * log(l)
            }
            if (q_o > 0) risk += q_o * (log(q_o) - (C[o] - log(norm)))
        }
        printf "%.17g\n", risk + ambiguity
    }'
}

# Number of the least of its arguments, counting from 1
index_of_least() {
    awk 'BEGIN {
        best = 1
        for (i = 2; i < ARGC; i++) if (ARGV[i] + 0 < ARGV[best] + 0) best = i
        print best
    }' "$@"
}

# Print a list as [a, b, c] with four decimals
format_list() {
    awk -v values="$*" 'BEGIN {
        n = split(values, v)
        printf "["
        for (i = 1; i <= n; i++) printf "%.4f%s", v[i], (i < n ? ", " : "]\n")
    }'
}

# The model needs a likelihood for every observation and state, a transition
# probability for every action and pair of states, and probabilities that sum to 1.
check_configuration() {
    awk -v actions="$CONFIG_ACTIONS" -v prior="$CONFIG_INITIAL_BELIEFS" \
        -v preferences="$CONFIG_LOG_PREFERENCES" -v likelihood="$CONFIG_LIKELIHOOD" \
        -v transitions="$CONFIG_TRANSITION_PROBS" -v observations="$CONFIG_OBSERVATIONS" '
    function fail(message) {
        print "ERROR: config.sh: " message > "/dev/stderr"
        failed = 1
        exit 1
    }
    function check_sum(total, what) {
        if (total < 0.999 || total > 1.001) fail(what " sums to " total ", not 1")
    }
    BEGIN {
        k = split(actions, names); n = split(prior, p); m = split(preferences, C)
        a_size = split(likelihood, A); b_size = split(transitions, B)
        if (a_size != m * n || b_size != k * n * n)
            fail(n " beliefs, " m " preferences and " k " action(s) need " m * n \
                " likelihoods and " k * n * n " transition probabilities; it has " \
                a_size " and " b_size)

        for (s = 1; s <= n; s++) total += p[s]
        check_sum(total, "the prior")
        for (s = 1; s <= n; s++) {
            total = 0
            for (o = 1; o <= m; o++) total += A[(o - 1) * n + s]
            check_sum(total, "the likelihood of state " s)
        }
        for (row = 1; row <= k * n; row++) {
            total = 0
            for (to = 1; to <= n; to++) total += B[(row - 1) * n + to]
            check_sum(total, "transition row " row)
        }
        t = split(observations, seen)
        for (i = 1; i <= t; i++)
            if (seen[i] !~ /^[0-9]+$/ || seen[i] < 1 || seen[i] > m)
                fail("observation " seen[i] " is not between 1 and " m)
    }'
}

# Main loop: perceive, plan, act.
run_simulation() {
    check_configuration || return 1

    local -a actions observations efe
    read -ra actions <<< "$CONFIG_ACTIONS"
    read -ra observations <<< "$CONFIG_OBSERVATIONS"
    local prior="$CONFIG_INITIAL_BELIEFS" cycle=0
    local observation beliefs vfe a action

    for observation in "${observations[@]}"; do
        cycle=$((cycle + 1))
        beliefs=$(update_beliefs "$prior" "$observation") || return 1
        vfe=$(calculate_vfe "$beliefs" "$prior" "$observation") || return 1
        efe=()
        for ((a = 1; a <= ${#actions[@]}; a++)); do
            efe+=("$(calculate_efe "$beliefs" "$a")") || return 1
        done
        action=$(index_of_least "${efe[@]}") || return 1

        printf 'Cycle %d: Observation=%d, VFE=%.4f, EFE=%s, Action=%d, Beliefs=%s\n' \
            "$cycle" "$observation" "$vfe" "$(format_list "${efe[@]}")" "$action" \
            "$(format_list "$beliefs")"
        echo "  Selected action: ${actions[action - 1]}"

        # The predicted beliefs become the next prior.
        prior=$(predict_beliefs "$beliefs" "$action") || return 1
    done

    echo "Simulation completed"
}

# Execute the simulation, unless this file is being sourced
if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
    run_simulation || exit 1
fi
