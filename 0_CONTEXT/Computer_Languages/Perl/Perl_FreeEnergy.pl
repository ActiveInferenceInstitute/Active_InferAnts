#!/usr/bin/perl

# Active inference on a discrete model. Perception minimizes variational free
# energy and planning minimizes expected free energy, as defined in
# ../FREE_ENERGY.md.

use strict;
use warnings;

package DiscreteAgent;

use List::Util qw(sum);

# a: P(o|s), one row per observation. b: per action, the probability of staying in
# a state and of moving to the next one. c: log preferences over observations.
# d: prior over the first state.
sub new {
    my ($class, %model) = @_;
    return bless { %model, beliefs => $model{d}, prior => $model{d} }, $class;
}

# Exact posterior q(s) proportional to P(o|s) p(s)
sub update_beliefs {
    my ($self, $observation) = @_;
    my $likelihood = $self->{a}[$observation - 1];
    my @joint = map { $likelihood->[$_] * $self->{prior}[$_] } 0 .. $#{ $self->{prior} };
    my $evidence = sum(@joint);
    $self->{beliefs} = [ map { $_ / $evidence } @joint ];
    return;
}

# Perception: F = E_q[ln q(s) - ln p(s) - ln P(o|s)]
sub variational_free_energy {
    my ($self, $observation) = @_;
    my $q = $self->{beliefs};
    return sum map {
        $q->[$_] * (log($q->[$_]) - log($self->{prior}[$_]) - log($self->{a}[$observation - 1][$_]))
    } grep { $q->[$_] > 0 } 0 .. $#$q;
}

# q(s'|a)
sub predict_beliefs {
    my ($self, $action) = @_;
    my ($stay, $advance) = @{ $self->{b}[$action - 1] };
    my $q = $self->{beliefs};
    # Index -1 wraps round to the last state.
    return [ map { $stay * $q->[$_] + $advance * $q->[$_ - 1] } 0 .. $#$q ];
}

# Planning: G(a) = KL[q(o|a) || p(o)] + E_q(s'|a)[H[P(o|s')]]
sub expected_free_energy {
    my ($self, $action) = @_;
    my $predicted = $self->predict_beliefs($action);
    my $log_norm = log(sum map { exp } @{ $self->{c} });
    my ($risk, $ambiguity) = (0, 0);
    for my $o (0 .. $#{ $self->{a} }) {
        my $row = $self->{a}[$o];
        my $q_o = sum map { $row->[$_] * $predicted->[$_] } 0 .. $#$row;
        $risk += $q_o * (log($q_o) - ($self->{c}[$o] - $log_norm));
        $ambiguity -= sum map { $predicted->[$_] * $row->[$_] * log($row->[$_]) } 0 .. $#$row;
    }
    return $risk + $ambiguity;
}

# One perception-action cycle; the predicted beliefs become the next prior.
sub step {
    my ($self, $observation) = @_;
    $self->update_beliefs($observation);
    my $vfe = $self->variational_free_energy($observation);
    my @efe = map { $self->expected_free_energy($_) } 1 .. @{ $self->{b} };
    my ($action) = sort { $efe[$a - 1] <=> $efe[$b - 1] || $a <=> $b } 1 .. @efe;
    $self->{prior} = $self->predict_beliefs($action);
    return ($vfe, \@efe, $action);
}

package main;

sub format_list {
    my ($values) = @_;
    return '[' . join(', ', map { sprintf '%.4f', $_ } @$values) . ']';
}

my $agent = DiscreteAgent->new(
    a => [ [0.8, 0.1, 0.1, 0.3], [0.1, 0.8, 0.1, 0.4], [0.1, 0.1, 0.8, 0.3] ],
    b => [ [0.9, 0.1], [0.1, 0.9] ],
    c => [ 0, 0.5, 0 ],
    d => [ (0.25) x 4 ],
);

my $cycle = 0;
for my $observation (1, 2, 3, 1, 2) {
    $cycle++;
    my ($vfe, $efe, $action) = $agent->step($observation);
    printf "Cycle %d: Observation=%d, VFE=%.4f, EFE=%s, Action=%d, Beliefs=%s\n",
        $cycle, $observation, $vfe, format_list($efe), $action, format_list($agent->{beliefs});
}
