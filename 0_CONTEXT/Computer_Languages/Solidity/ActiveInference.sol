// SPDX-License-Identifier: CC-BY-4.0
pragma solidity ^0.8.0;

/**
 * @title Active Inference in Solidity
 * @notice Perception minimizes variational free energy and planning minimizes
 *         expected free energy, as defined in ../FREE_ENERGY.md.
 * @dev Signed fixed-point arithmetic with 1e18 precision (WAD). Observations and
 *      actions count from 1.
 */
contract ActiveInference {
    int256 internal constant WAD = 1e18;
    int256 internal constant LN_2 = 693147180559945309;
    /// @dev ln(e^0 + e^0.5 + e^0), which normalizes the preferences.
    int256 internal constant PREFERENCE_LOG_NORM = 1294376769417643120;

    uint256 public constant N_STATES = 4;
    uint256 public constant N_OBSERVATIONS = 3;
    uint256 public constant N_ACTIONS = 2;

    int256[N_STATES] public beliefs;
    int256[N_STATES] public prior;
    uint256 public cycle;
    uint256 public lastAction;
    int256 public lastVariationalFreeEnergy;

    event CycleCompleted(
        uint256 indexed cycle,
        uint256 observation,
        int256 variationalFreeEnergy,
        int256[N_ACTIONS] expectedFreeEnergy,
        uint256 action,
        int256[N_STATES] beliefs
    );

    constructor() {
        for (uint256 s = 0; s < N_STATES; s++) {
            prior[s] = WAD / int256(N_STATES);
            beliefs[s] = prior[s];
        }
    }

    /// @notice P(o|s), indexed [observation][state].
    function likelihood() public pure returns (int256[N_STATES][N_OBSERVATIONS] memory a) {
        a[0] = [int256(0.8e18), 0.1e18, 0.1e18, 0.3e18];
        a[1] = [int256(0.1e18), 0.8e18, 0.1e18, 0.4e18];
        a[2] = [int256(0.1e18), 0.1e18, 0.8e18, 0.3e18];
    }

    /// @notice Per action, the probability of staying; otherwise the next state follows.
    function stayProbability(uint256 action) public pure returns (int256) {
        return action == 1 ? int256(0.9e18) : int256(0.1e18);
    }

    /// @notice Log preferences over observations, up to a constant.
    function logPreference(uint256 observation) public pure returns (int256) {
        return observation == 2 ? int256(0.5e18) : int256(0);
    }

    /// @notice Run one perception-action cycle.
    function step(uint256 observation) external returns (uint256 action) {
        require(observation >= 1 && observation <= N_OBSERVATIONS, "Invalid observation");
        int256[N_STATES] memory p = prior;
        int256[N_STATES] memory q = _posterior(p, observation);
        int256 vfe = variationalFreeEnergy(q, p, observation);

        int256[N_ACTIONS] memory efe;
        action = 1;
        for (uint256 a = 1; a <= N_ACTIONS; a++) {
            efe[a - 1] = expectedFreeEnergy(q, a);
            if (efe[a - 1] < efe[action - 1]) action = a;
        }

        beliefs = q;
        prior = predictBeliefs(q, action); // the predicted beliefs become the next prior
        lastAction = action;
        lastVariationalFreeEnergy = vfe;
        cycle++;
        emit CycleCompleted(cycle, observation, vfe, efe, action, q);
    }

    /// @dev Exact posterior q(s) proportional to P(o|s) p(s).
    function _posterior(int256[N_STATES] memory p, uint256 observation)
        internal
        pure
        returns (int256[N_STATES] memory q)
    {
        int256[N_STATES] memory row = likelihood()[observation - 1];
        int256 total = 0;
        for (uint256 s = 0; s < N_STATES; s++) {
            q[s] = (row[s] * p[s]) / WAD;
            total += q[s];
        }
        require(total > 0, "Beliefs collapsed");
        for (uint256 s = 0; s < N_STATES; s++) q[s] = (q[s] * WAD) / total;
    }

    /// @notice Perception: F = E_q[ln q(s) - ln p(s) - ln P(o|s)].
    function variationalFreeEnergy(
        int256[N_STATES] memory q,
        int256[N_STATES] memory p,
        uint256 observation
    ) public pure returns (int256 vfe) {
        int256[N_STATES] memory row = likelihood()[observation - 1];
        for (uint256 s = 0; s < N_STATES; s++) {
            if (q[s] > 0) vfe += (q[s] * (ln(q[s]) - ln(p[s]) - ln(row[s]))) / WAD;
        }
    }

    /// @notice q(s'|a).
    function predictBeliefs(int256[N_STATES] memory q, uint256 action)
        public
        pure
        returns (int256[N_STATES] memory predicted)
    {
        int256 stay = stayProbability(action);
        for (uint256 s = 0; s < N_STATES; s++) {
            int256 previous = q[(s + N_STATES - 1) % N_STATES];
            predicted[s] = (stay * q[s] + (WAD - stay) * previous) / WAD;
        }
    }

    /// @notice Planning: G(a) = KL[q(o|a) || p(o)] + E_q(s'|a)[H[P(o|s')]].
    function expectedFreeEnergy(int256[N_STATES] memory q, uint256 action)
        public
        pure
        returns (int256 efe)
    {
        int256[N_STATES] memory predicted = predictBeliefs(q, action);
        int256[N_STATES][N_OBSERVATIONS] memory a = likelihood();
        for (uint256 o = 0; o < N_OBSERVATIONS; o++) {
            int256 qo = 0;
            for (uint256 s = 0; s < N_STATES; s++) {
                int256 joint = (a[o][s] * predicted[s]) / WAD;
                qo += joint;
                efe -= (joint * ln(a[o][s])) / WAD; // ambiguity
            }
            int256 logPreferred = logPreference(o + 1) - PREFERENCE_LOG_NORM;
            efe += (qo * (ln(qo) - logPreferred)) / WAD; // risk
        }
    }

    /// @notice Natural logarithm of a positive WAD number, by repeated squaring.
    function ln(int256 x) public pure returns (int256) {
        require(x > 0, "ln of a non-positive number");
        int256 log2 = 0;
        while (x < WAD) {
            x *= 2;
            log2 -= WAD;
        }
        while (x >= 2 * WAD) {
            x /= 2;
            log2 += WAD;
        }
        for (int256 bit = WAD / 2; bit > 0; bit /= 2) {
            x = (x * x) / WAD;
            if (x >= 2 * WAD) {
                x /= 2;
                log2 += bit;
            }
        }
        return (log2 * LN_2) / WAD;
    }
}
