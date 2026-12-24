<?php

/**
 * Active Inference Agent Implementation in PHP
 *
 * Perception minimizes variational free energy and planning minimizes expected
 * free energy, as defined in ../FREE_ENERGY.md.
 */

class ActiveInferenceAgent {
    private int $nStates;
    private int $nObservations;
    private int $nActions;
    private array $beliefs;
    private array $dVector;    // P(s) - prior over the first state
    private array $prior;      // prior used by the latest belief update
    private array $nextPrior;  // prior for the next belief update
    private ?int $lastObservation = null;
    private array $aMatrix;  // P(o|s) - observation likelihood
    private array $bMatrix;  // P(s'|s,a) - state transitions
    private array $cVector;  // log preferences over observations, up to a constant
    private float $precision;
    private float $learningRate;

    // History for analysis
    private array $beliefHistory = [];
    private array $actionHistory = [];
    private array $observationHistory = [];
    private array $freeEnergyHistory = [];

    /**
     * Constructor
     */
    public function __construct(int $nStates, int $nObservations, int $nActions,
                               float $precision = 1.0, float $learningRate = 0.1) {
        $this->nStates = $nStates;
        $this->nObservations = $nObservations;
        $this->nActions = $nActions;
        $this->precision = $precision;
        $this->learningRate = $learningRate;

        $this->initializeGenerativeModel();
        $this->resetBeliefs();
        $this->beliefHistory[] = $this->beliefs;
    }

    /**
     * Replace the generative model and return to its prior. The model is indexed
     * $a[observation][state] and $b[action][state][next state].
     */
    public function setGenerativeModel(array $a, array $b, array $c, array $d): void {
        $this->aMatrix = $a;
        $this->bMatrix = $b;
        $this->cVector = $c;
        $this->dVector = $d;
        $this->resetBeliefs();
    }

    private function resetBeliefs(): void {
        $this->beliefs = $this->prior = $this->nextPrior = $this->dVector;
        $this->lastObservation = null;
    }

    /**
     * Initialize the generative model matrices
     */
    private function initializeGenerativeModel(): void {
        // Initialize A matrix (observation likelihood)
        $this->aMatrix = [];
        for ($o = 0; $o < $this->nObservations; $o++) {
            $this->aMatrix[$o] = [];
            for ($s = 0; $s < $this->nStates; $s++) {
                // Diagonal structure with some noise
                if (($s % $this->nObservations) === $o) {
                    $this->aMatrix[$o][$s] = 0.8;
                } else {
                    $this->aMatrix[$o][$s] = 0.2 / ($this->nObservations - 1);
                }
            }
        }

        // Initialize B matrix (state transitions)
        $this->bMatrix = [];
        for ($a = 0; $a < $this->nActions; $a++) {
            $this->bMatrix[$a] = [];
            for ($s = 0; $s < $this->nStates; $s++) {
                $this->bMatrix[$a][$s] = [];
                for ($sNext = 0; $sNext < $this->nStates; $sNext++) {
                    // Action-specific transition patterns
                    if ($sNext === (($s + $a + 1) % $this->nStates)) {
                        $this->bMatrix[$a][$s][$sNext] = 0.7;
                    } elseif ($sNext === $s) {
                        $this->bMatrix[$a][$s][$sNext] = 0.2;
                    } else {
                        $this->bMatrix[$a][$s][$sNext] = 0.1 / ($this->nStates - 2);
                    }
                }
            }
        }

        // Initialize C vector (log preferences: higher is preferred)
        $this->cVector = [];
        for ($o = 0; $o < $this->nObservations; $o++) {
            $this->cVector[$o] = ($o === 0) ? 0.5 : 0.0;
        }

        // Initialize D vector (prior beliefs)
        $this->dVector = [];
        for ($s = 0; $s < $this->nStates; $s++) {
            $this->dVector[$s] = 1.0 / $this->nStates;
        }
    }

    /**
     * Update beliefs based on observation using Bayesian inference
     */
    public function updateBeliefs(int $observation): void {
        // Get likelihood for this observation
        $likelihood = $this->aMatrix[$observation];

        // Compute posterior: P(s|o) ∝ P(o|s) * P(s)
        $posterior = [];
        for ($s = 0; $s < $this->nStates; $s++) {
            $posterior[$s] = $likelihood[$s] * $this->nextPrior[$s];
        }

        // Normalize
        $sum = array_sum($posterior);
        if ($sum <= 0) {
            throw new DomainException('The model gives this observation no probability');
        }
        $this->prior = $this->nextPrior;
        for ($s = 0; $s < $this->nStates; $s++) {
            $this->beliefs[$s] = $posterior[$s] / $sum;
        }
        // Unless an action is taken, the next observation is about the same state.
        $this->nextPrior = $this->beliefs;
        $this->lastObservation = $observation;

        // Store in history
        $this->beliefHistory[] = $this->beliefs;
        $this->observationHistory[] = $observation;
    }

    /**
     * Select action by minimizing expected free energy
     */
    public function selectAction(): int {
        $minEfe = PHP_FLOAT_MAX;
        $bestAction = 0;

        for ($action = 0; $action < $this->nActions; $action++) {
            $efe = $this->calculateExpectedFreeEnergy($action);

            if ($efe < $minEfe) {
                $minEfe = $efe;
                $bestAction = $action;
            }
        }

        $this->actionHistory[] = $bestAction;
        return $bestAction;
    }

    /**
     * Predict beliefs after taking an action
     */
    private function predictBeliefs(int $action): array {
        $predictedBeliefs = array_fill(0, $this->nStates, 0.0);

        for ($sNext = 0; $sNext < $this->nStates; $sNext++) {
            for ($s = 0; $s < $this->nStates; $s++) {
                $predictedBeliefs[$sNext] += $this->bMatrix[$action][$s][$sNext] * $this->beliefs[$s];
            }
        }

        return $predictedBeliefs;
    }

    /**
     * Planning: G(a) = KL[q(o|a) || p(o)] + E_q(s'|a)[H[P(o|s')]] (risk + ambiguity)
     */
    public function calculateExpectedFreeEnergy(int $action): float {
        $predictedBeliefs = $this->predictBeliefs($action);
        $logNorm = log(array_sum(array_map('exp', $this->cVector)));
        $risk = 0.0;
        $ambiguity = 0.0;

        for ($o = 0; $o < $this->nObservations; $o++) {
            $qO = 0.0;
            for ($s = 0; $s < $this->nStates; $s++) {
                $likelihood = $this->aMatrix[$o][$s];
                $qO += $likelihood * $predictedBeliefs[$s];
                if ($likelihood > 0) {
                    $ambiguity -= $predictedBeliefs[$s] * $likelihood * log($likelihood);
                }
            }
            if ($qO > 0) {
                $risk += $qO * (log($qO) - ($this->cVector[$o] - $logNorm));
            }
        }

        return $risk + $ambiguity;
    }

    /**
     * Perception: F = E_q[ln q(s) - ln p(s) - ln P(o|s)] for the latest observation
     */
    public function calculateVariationalFreeEnergy(): float {
        if ($this->lastObservation === null) {
            throw new LogicException('Variational free energy needs an observation');
        }

        $fe = 0.0;
        for ($s = 0; $s < $this->nStates; $s++) {
            $q = $this->beliefs[$s];
            if ($q > 0) {
                $likelihood = $this->aMatrix[$this->lastObservation][$s];
                $fe += $q * (log($q) - log($this->prior[$s]) - log($likelihood));
            }
        }
        return $fe;
    }

    /**
     * Execute one perception-action cycle
     */
    public function step(int $observation): int {
        $this->updateBeliefs($observation);
        $action = $this->selectAction();
        $this->freeEnergyHistory[] = $this->calculateVariationalFreeEnergy();
        $this->nextPrior = $this->predictBeliefs($action);  // the state after the action
        return $action;
    }

    /**
     * Learn from experience
     */
    public function learn(int $observation, int $action, int $nextObservation): void {
        // Simple learning: reinforce the most likely state
        $maxState = array_keys($this->beliefs, max($this->beliefs))[0];

        // Update A matrix
        $this->aMatrix[$observation][$maxState] += $this->learningRate;

        // Renormalize P(o|s) over the observations of that state
        $columnSum = array_sum(array_column($this->aMatrix, $maxState));
        for ($o = 0; $o < $this->nObservations; $o++) {
            $this->aMatrix[$o][$maxState] /= $columnSum;
        }
    }

    /**
     * Calculate belief entropy
     */
    public function calculateBeliefEntropy(): float {
        $entropy = 0.0;
        for ($s = 0; $s < $this->nStates; $s++) {
            if ($this->beliefs[$s] > 0) {
                $entropy -= $this->beliefs[$s] * log($this->beliefs[$s]);
            }
        }
        return $entropy;
    }

    /**
     * Get current beliefs
     */
    public function getBeliefs(): array {
        return $this->beliefs;
    }

    /**
     * Get belief history
     */
    public function getBeliefHistory(): array {
        return $this->beliefHistory;
    }

    /**
     * Print agent statistics
     */
    public function printStatistics(): void {
        echo "Active Inference Agent Statistics:\n";
        echo "=====================================\n";
        echo "States: {$this->nStates}, Observations: {$this->nObservations}, Actions: {$this->nActions}\n";
        echo "Precision: {$this->precision}, Learning Rate: {$this->learningRate}\n";

        if (!empty($this->actionHistory)) {
            echo "Total steps: " . count($this->actionHistory) . "\n";
            echo "Final beliefs: [";
            for ($s = 0; $s < $this->nStates; $s++) {
                echo number_format($this->beliefs[$s], 3);
                if ($s < $this->nStates - 1) {
                    echo ", ";
                }
            }
            echo "]\n";

            if (!empty($this->freeEnergyHistory)) {
                $finalFe = end($this->freeEnergyHistory);
                echo "Final free energy: " . number_format($finalFe, 4) . "\n";
            }

            $entropy = $this->calculateBeliefEntropy();
            echo "Belief entropy: " . number_format($entropy, 4) . "\n";
        } else {
            echo "No steps taken yet.\n";
        }
    }

    /**
     * Get comprehensive statistics
     */
    public function getStatistics(): array {
        $stats = [
            'n_states' => $this->nStates,
            'n_observations' => $this->nObservations,
            'n_actions' => $this->nActions,
            'precision' => $this->precision,
            'learning_rate' => $this->learningRate,
            'current_beliefs' => $this->beliefs,
            'total_steps' => count($this->actionHistory),
            'belief_history_length' => count($this->beliefHistory)
        ];

        if (!empty($this->freeEnergyHistory)) {
            $stats['final_free_energy'] = end($this->freeEnergyHistory);
            $stats['free_energy_history'] = $this->freeEnergyHistory;
        }

        if (!empty($this->actionHistory)) {
            $stats['action_history'] = $this->actionHistory;
            $stats['observation_history'] = $this->observationHistory;
        }

        $stats['belief_entropy'] = $this->calculateBeliefEntropy();

        return $stats;
    }
}

/**
 * Demonstration class
 */
class ActiveInferenceDemo {
    /**
     * Run the agent on the model of ../FREE_ENERGY.md. Observations and actions are
     * printed counting from 1.
     */
    public static function runReferenceCheck(): void {
        $b = [];
        foreach ([0.9, 0.1] as $a => $stay) {
            for ($s = 0; $s < 4; $s++) {
                $b[$a][$s] = array_fill(0, 4, 0.0);
                $b[$a][$s][$s] = $stay;
                $b[$a][$s][($s + 1) % 4] = 1 - $stay;
            }
        }
        $agent = new ActiveInferenceAgent(4, 3, 2);
        $agent->setGenerativeModel(
            [[0.8, 0.1, 0.1, 0.3], [0.1, 0.8, 0.1, 0.4], [0.1, 0.1, 0.8, 0.3]],
            $b, [0.0, 0.5, 0.0], [0.25, 0.25, 0.25, 0.25]
        );

        $list = fn(array $values): string =>
            '[' . implode(', ', array_map(fn($v) => sprintf('%.4f', $v), $values)) . ']';
        echo "Reference check (see FREE_ENERGY.md):\n";
        foreach ([1, 2, 3, 1, 2] as $i => $observation) {
            $action = $agent->step($observation - 1);
            $efe = [$agent->calculateExpectedFreeEnergy(0), $agent->calculateExpectedFreeEnergy(1)];
            printf("Cycle %d: Observation=%d, VFE=%.4f, EFE=%s, Action=%d, Beliefs=%s\n",
                $i + 1, $observation, $agent->calculateVariationalFreeEnergy(), $list($efe),
                $action + 1, $list($agent->getBeliefs()));
        }
        echo "\n";
    }

    public static function run(): void {
        echo "🧠 Active Inference PHP Implementation\n";
        echo "=====================================\n\n";

        // Create agent
        $nStates = 3;
        $nObservations = 3;
        $nActions = 2;

        echo "Creating agent with {$nStates} states, {$nObservations} observations, {$nActions} actions...\n\n";

        $agent = new ActiveInferenceAgent($nStates, $nObservations, $nActions, 1.0, 0.1);

        // Print initial beliefs
        echo "Initial beliefs: [";
        $beliefs = $agent->getBeliefs();
        for ($s = 0; $s < count($beliefs); $s++) {
            echo number_format($beliefs[$s], 3);
            if ($s < count($beliefs) - 1) {
                echo ", ";
            }
        }
        echo "]\n\n";

        // Run simulation
        $nSteps = 10;
        echo "Running simulation for {$nSteps} steps...\n\n";

        for ($step = 1; $step <= $nSteps; $step++) {
            // Generate random observation
            $observation = random_int(0, $nObservations - 1);

            echo "Step {$step}:\n";
            echo "  Observation: {$observation}\n";

            // Execute perception-action cycle
            $action = $agent->step($observation);

            echo "  Selected action: {$action}\n";

            // Print current beliefs
            $currentBeliefs = $agent->getBeliefs();
            echo "  Updated beliefs: [";
            for ($s = 0; $s < count($currentBeliefs); $s++) {
                echo number_format($currentBeliefs[$s], 3);
                if ($s < count($currentBeliefs) - 1) {
                    echo ", ";
                }
            }
            echo "]\n";

            // Print free energy
            $stats = $agent->getStatistics();
            if (isset($stats['final_free_energy'])) {
                echo "  Free energy: " . number_format($stats['final_free_energy'], 4) . "\n";
            }

            echo "\n";
        }

        // Print final statistics
        echo "\n";
        $agent->printStatistics();

        echo "\n✅ PHP Active Inference simulation completed!\n";
    }

    /**
     * Multi-agent simulation demo
     */
    public static function runMultiAgentDemo(): void {
        echo "\n🐜 Multi-Agent PHP Demo\n";
        echo "======================\n\n";

        $nAgents = 3;
        $agents = [];

        // Create multiple agents
        for ($i = 0; $i < $nAgents; $i++) {
            $agents[] = new ActiveInferenceAgent(3, 3, 2, 1.0, 0.1);
        }

        // Run multi-agent simulation
        for ($step = 1; $step <= 5; $step++) {
            echo "Multi-agent Step {$step}:\n";

            for ($i = 0; $i < $nAgents; $i++) {
                $observation = random_int(0, 2);
                $action = $agents[$i]->step($observation);

                $beliefs = $agents[$i]->getBeliefs();
                $maxBelief = max($beliefs);

                echo "  Agent " . ($i + 1) . ": Obs={$observation}, Action={$action}, ";
                echo "Best Belief=" . number_format($maxBelief, 3) . "\n";
            }
            echo "\n";
        }

        echo "✅ Multi-agent simulation completed!\n";
    }
}

// Run the demo if this file is executed directly
if (basename(__FILE__) === basename($_SERVER['PHP_SELF'] ?? __FILE__)) {
    // A warning means a calculation used a missing value, so stop with an error.
    set_error_handler(function (int $severity, string $message, string $file, int $line): bool {
        throw new ErrorException($message, 0, $severity, $file, $line);
    });
    ActiveInferenceDemo::runReferenceCheck();
    ActiveInferenceDemo::run();
    ActiveInferenceDemo::runMultiAgentDemo();
}
?>
