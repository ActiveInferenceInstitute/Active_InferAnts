#!/bin/bash

#########################################################################
# Configuration File for Active Inference Simulation in Shell
# This file contains all configurable parameters for the simulation
#########################################################################

# Actions, separated by spaces
export CONFIG_ENVIRONMENT="left right"

# Initial Beliefs (probabilities for 2 states)
export CONFIG_INITIAL_BELIEFS="0.5 0.5"

# Agent Preferences (one per state)
export CONFIG_PREFERENCES="0.7 0.3"

# Transition Probabilities (2 actions x 2 states x 2 states, each row sums to 1)
export CONFIG_TRANSITION_PROBS="0.8 0.2 0.6 0.4 0.3 0.7 0.9 0.1"

# Simulation Parameters (precision is the number of decimal digits in bc)
export CONFIG_TIME_STEPS=15
export CONFIG_PRECISION=20


#########################################################################
# Validation Functions
#########################################################################

validate_config() {
    # Validate probability arrays
    local beliefs_sum=0
    for belief in ${CONFIG_INITIAL_BELIEFS}; do
        beliefs_sum=$(echo "$beliefs_sum + $belief" | bc -l)
    done

    if (( $(echo "$beliefs_sum < 0.99 || $beliefs_sum > 1.01" | bc -l) )); then
        echo "ERROR: Initial beliefs must sum to 1.0, got $beliefs_sum" >&2
        return 1
    fi

    local prefs_sum=0
    for pref in ${CONFIG_PREFERENCES}; do
        prefs_sum=$(echo "$prefs_sum + $pref" | bc -l)
    done

    if (( $(echo "$prefs_sum < 0.99 || $prefs_sum > 1.01" | bc -l) )); then
        echo "ERROR: Preferences must sum to 1.0, got $prefs_sum" >&2
        return 1
    fi

    # Validate ranges
    if (( CONFIG_TIME_STEPS < 1 || CONFIG_TIME_STEPS > 1000 )); then
        echo "ERROR: Time steps must be between 1 and 1000" >&2
        return 1
    fi

    if (( CONFIG_PRECISION < 1 || CONFIG_PRECISION > 10000 )); then
        echo "ERROR: Precision must be between 1 and 10000" >&2
        return 1
    fi

    return 0
}

# Validate configuration on load (use return 1 so sourcing shell is not killed)
if ! validate_config; then
    echo "Configuration validation failed!" >&2
    return 1
fi

# Configuration loaded and validated successfully
