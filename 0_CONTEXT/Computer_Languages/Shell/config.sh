#!/bin/bash

#########################################################################
# Configuration File for Active Inference Simulation in Shell
#
# The defaults are the model of ../FREE_ENERGY.md. Every list is separated by
# spaces.
#########################################################################

# Actions
export CONFIG_ACTIONS="stay advance"

# Prior beliefs over the first state (one probability per state)
export CONFIG_INITIAL_BELIEFS="0.25 0.25 0.25 0.25"

# Log preferences (one per observation, up to a constant; higher is preferred)
export CONFIG_LOG_PREFERENCES="0.0 0.5 0.0"

# Likelihood P(o|s): one row per observation, one column per state. Each column
# sums to 1.
export CONFIG_LIKELIHOOD="
0.8 0.1 0.1 0.3
0.1 0.8 0.1 0.4
0.1 0.1 0.8 0.3"

# Transitions P(s'|s,a): for each action, one row per current state and one
# column per next state. Each row sums to 1.
export CONFIG_TRANSITION_PROBS="
0.9 0.1 0.0 0.0
0.0 0.9 0.1 0.0
0.0 0.0 0.9 0.1
0.1 0.0 0.0 0.9

0.1 0.9 0.0 0.0
0.0 0.1 0.9 0.0
0.0 0.0 0.1 0.9
0.9 0.0 0.0 0.1"

# The observations the agent receives, counting from 1
export CONFIG_OBSERVATIONS="1 2 3 1 2"
