#!/usr/bin/env tclsh
# Active Inference Implementation in Tcl
#
# Perception minimizes variational free energy and planning minimizes expected
# free energy, as defined in ../FREE_ENERGY.md.

package require Tcl 8.5 9.0

# A is P(o|s), one row per observation. B gives, per action, the probability of
# staying and of moving to the next state. C holds log preferences.
proc create_agent {} {
    set prior {0.25 0.25 0.25 0.25}
    return [dict create beliefs $prior prior $prior \
        A {{0.8 0.1 0.1 0.3} {0.1 0.8 0.1 0.4} {0.1 0.1 0.8 0.3}} \
        B {{0.9 0.1} {0.1 0.9}} \
        C {0.0 0.5 0.0}]
}

# Exact posterior q(s) proportional to P(o|s) p(s)
proc update_beliefs {agentVar obs} {
    upvar $agentVar agent
    set joint {}
    set total 0.0
    foreach l [lindex [dict get $agent A] [expr {$obs - 1}]] p [dict get $agent prior] {
        set v [expr {$l * $p}]
        lappend joint $v
        set total [expr {$total + $v}]
    }
    set beliefs {}
    foreach v $joint { lappend beliefs [expr {$v / $total}] }
    dict set agent beliefs $beliefs
}

# Perception: F = E_q[ln q(s) - ln p(s) - ln P(o|s)]
proc variational_free_energy {agent obs} {
    set vfe 0.0
    foreach q [dict get $agent beliefs] p [dict get $agent prior] \
            l [lindex [dict get $agent A] [expr {$obs - 1}]] {
        if {$q > 0} {
            set vfe [expr {$vfe + $q * (log($q) - log($p) - log($l))}]
        }
    }
    return $vfe
}

# q(s'|a)
proc predict_beliefs {agent action} {
    lassign [lindex [dict get $agent B] [expr {$action - 1}]] stay advance
    set previous [lindex [dict get $agent beliefs] end]
    set predicted {}
    foreach q [dict get $agent beliefs] {
        lappend predicted [expr {$stay * $q + $advance * $previous}]
        set previous $q
    }
    return $predicted
}

# Planning: G(a) = KL[q(o|a) || p(o)] + E_q(s'|a)[H[P(o|s')]]
proc expected_free_energy {agent action} {
    set predicted [predict_beliefs $agent $action]
    set norm 0.0
    foreach c [dict get $agent C] { set norm [expr {$norm + exp($c)}] }
    set risk 0.0
    set ambiguity 0.0
    foreach row [dict get $agent A] c [dict get $agent C] {
        set q_o 0.0
        foreach l $row p $predicted {
            set q_o [expr {$q_o + $l * $p}]
            set ambiguity [expr {$ambiguity - $p * $l * log($l)}]
        }
        set risk [expr {$risk + $q_o * (log($q_o) - ($c - log($norm)))}]
    }
    return [expr {$risk + $ambiguity}]
}

# One perception-action cycle: {VFE, EFE per action, action}. The predicted
# beliefs become the next prior.
proc step {agentVar obs} {
    upvar $agentVar agent
    update_beliefs agent $obs
    set vfe [variational_free_energy $agent $obs]
    set efe {}
    set best 1
    for {set action 1} {$action <= [llength [dict get $agent B]]} {incr action} {
        lappend efe [expected_free_energy $agent $action]
        if {[lindex $efe end] < [lindex $efe [expr {$best - 1}]]} { set best $action }
    }
    dict set agent prior [predict_beliefs $agent $best]
    return [list $vfe $efe $best]
}

proc format_list {values} {
    set parts {}
    foreach v $values { lappend parts [format "%.4f" $v] }
    return "\[[join $parts {, }]\]"
}

# --- Main ---
puts "Tcl Active Inference Demo"

set agent [create_agent]
set cycle 0
foreach obs {1 2 3 1 2} {
    incr cycle
    lassign [step agent $obs] vfe efe action
    puts [format "Cycle %d: Observation=%d, VFE=%.4f, EFE=%s, Action=%d, Beliefs=%s" \
        $cycle $obs $vfe [format_list $efe] $action [format_list [dict get $agent beliefs]]]
}
