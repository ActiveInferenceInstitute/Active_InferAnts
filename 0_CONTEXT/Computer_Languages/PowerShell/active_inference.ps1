<#
.SYNOPSIS
    Active Inference Implementation in PowerShell

.DESCRIPTION
    Perception minimizes variational free energy and planning minimizes expected
    free energy, as defined in ../FREE_ENERGY.md.
#>

class ActiveInferenceAgent {
    [double[]]$Beliefs = @(0.25, 0.25, 0.25, 0.25)
    [double[]]$Prior = @(0.25, 0.25, 0.25, 0.25)
    # P(o|s), one row per observation
    [double[][]]$A = @(
        @(0.8, 0.1, 0.1, 0.3),
        @(0.1, 0.8, 0.1, 0.4),
        @(0.1, 0.1, 0.8, 0.3)
    )
    # Per action: probability of staying, and of moving to the next state
    [double[][]]$B = @(
        @(0.9, 0.1),
        @(0.1, 0.9)
    )
    # Log preferences over observations
    [double[]]$C = @(0.0, 0.5, 0.0)

    # Exact posterior q(s) proportional to P(o|s) p(s)
    [void]UpdateBeliefs([int]$obs) {
        $total = 0.0
        $joint = [double[]]::new($this.Prior.Length)
        for ($s = 0; $s -lt $joint.Length; $s++) {
            $joint[$s] = $this.A[$obs - 1][$s] * $this.Prior[$s]
            $total += $joint[$s]
        }
        for ($s = 0; $s -lt $joint.Length; $s++) { $joint[$s] /= $total }
        $this.Beliefs = $joint
    }

    # Perception: F = E_q[ln q(s) - ln p(s) - ln P(o|s)]
    [double]CalculateVariationalFreeEnergy([int]$obs) {
        $vfe = 0.0
        for ($s = 0; $s -lt $this.Beliefs.Length; $s++) {
            $q = $this.Beliefs[$s]
            if ($q -gt 0) {
                $vfe += $q * ([Math]::Log($q) - [Math]::Log($this.Prior[$s]) -
                    [Math]::Log($this.A[$obs - 1][$s]))
            }
        }
        return $vfe
    }

    # q(s'|a)
    [double[]]PredictBeliefs([int]$action) {
        $stay, $advance = $this.B[$action - 1]
        $predicted = [double[]]::new($this.Beliefs.Length)
        for ($s = 0; $s -lt $predicted.Length; $s++) {
            # Index -1 wraps round to the last state.
            $predicted[$s] = $stay * $this.Beliefs[$s] + $advance * $this.Beliefs[$s - 1]
        }
        return $predicted
    }

    # Planning: G(a) = KL[q(o|a) || p(o)] + E_q(s'|a)[H[P(o|s')]]
    [double]CalculateExpectedFreeEnergy([int]$action) {
        $predicted = $this.PredictBeliefs($action)
        $norm = 0.0
        foreach ($preference in $this.C) { $norm += [Math]::Exp($preference) }
        $risk = 0.0
        $ambiguity = 0.0
        for ($o = 0; $o -lt $this.A.Length; $o++) {
            $qO = 0.0
            for ($s = 0; $s -lt $predicted.Length; $s++) {
                $likelihood = $this.A[$o][$s]
                $qO += $likelihood * $predicted[$s]
                $ambiguity -= $predicted[$s] * $likelihood * [Math]::Log($likelihood)
            }
            $risk += $qO * ([Math]::Log($qO) - ($this.C[$o] - [Math]::Log($norm)))
        }
        return $risk + $ambiguity
    }

    # One perception-action cycle; the predicted beliefs become the next prior.
    [hashtable]Step([int]$obs) {
        $this.UpdateBeliefs($obs)
        $vfe = $this.CalculateVariationalFreeEnergy($obs)
        $efe = [double[]]::new($this.B.Length)
        $best = 1
        for ($action = 1; $action -le $efe.Length; $action++) {
            $efe[$action - 1] = $this.CalculateExpectedFreeEnergy($action)
            if ($efe[$action - 1] -lt $efe[$best - 1]) { $best = $action }
        }
        $this.Prior = $this.PredictBeliefs($best)
        return @{ VFE = $vfe; EFE = $efe; Action = $best }
    }
}

function Format-List4([double[]]$Values) {
    "[" + (($Values | ForEach-Object { "{0:F4}" -f $_ }) -join ", ") + "]"
}

# Main
Write-Output "PowerShell Active Inference Demo"

$agent = [ActiveInferenceAgent]::new()
$cycle = 0
foreach ($obs in 1, 2, 3, 1, 2) {
    $cycle++
    $r = $agent.Step($obs)
    Write-Output ("Cycle {0}: Observation={1}, VFE={2:F4}, EFE={3}, Action={4}, Beliefs={5}" -f `
        $cycle, $obs, $r.VFE, (Format-List4 $r.EFE), $r.Action, (Format-List4 $agent.Beliefs))
}
