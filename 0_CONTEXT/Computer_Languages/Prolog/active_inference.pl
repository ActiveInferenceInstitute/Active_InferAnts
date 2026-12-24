% Active Inference Implementation in Prolog
%
% Perception minimizes variational free energy and planning minimizes expected
% free energy, as defined in ../FREE_ENERGY.md.

% a_matrix(Observation, P(o|s) for each state)
a_matrix(1, [0.8, 0.1, 0.1, 0.3]).
a_matrix(2, [0.1, 0.8, 0.1, 0.4]).
a_matrix(3, [0.1, 0.1, 0.8, 0.3]).

% b_matrix(Action, probability of staying, probability of moving to the next state)
b_matrix(1, 0.9, 0.1).
b_matrix(2, 0.1, 0.9).

% c_vector(Observation, log preference)
c_vector(1, 0.0).
c_vector(2, 0.5).
c_vector(3, 0.0).

% Prior over the first state
d_vector([0.25, 0.25, 0.25, 0.25]).

times(X, Y, Z) :- Z is X * Y.

dot(Xs, Ys, Sum) :-
    maplist(times, Xs, Ys, Products),
    sum_list(Products, Sum).

% Exact posterior q(s) proportional to P(o|s) p(s)
update_beliefs(Observation, Prior, Beliefs) :-
    a_matrix(Observation, Likelihood),
    maplist(times, Likelihood, Prior, Joint),
    sum_list(Joint, Total),
    maplist([J, Q]>>(Q is J / Total), Joint, Beliefs).

% Perception: F = E_q[ln q(s) - ln p(s) - ln P(o|s)]
variational_free_energy(Observation, Prior, Beliefs, VFE) :-
    a_matrix(Observation, Likelihood),
    maplist([Q, P, L, F]>>(Q > 0 -> F is Q * (log(Q) - log(P) - log(L)) ; F = 0),
            Beliefs, Prior, Likelihood, Terms),
    sum_list(Terms, VFE).

% q(s'|a)
predict_beliefs(Beliefs, Action, Predicted) :-
    b_matrix(Action, Stay, Advance),
    append(Front, [Last], Beliefs),
    maplist([Q, Previous, S]>>(S is Stay * Q + Advance * Previous),
            Beliefs, [Last|Front], Predicted).

% Planning: G(a) = KL[q(o|a) || p(o)] + E_q(s'|a)[H[P(o|s')]]
expected_free_energy(Beliefs, Action, EFE) :-
    predict_beliefs(Beliefs, Action, Predicted),
    aggregate_all(sum(exp(C)), c_vector(_, C), Norm),
    findall(Term, (
        a_matrix(Observation, Likelihood),
        c_vector(Observation, Preference),
        dot(Likelihood, Predicted, QO),
        Risk is QO * (log(QO) - (Preference - log(Norm))),
        maplist([L, H]>>(H is -L * log(L)), Likelihood, Surprise),
        dot(Surprise, Predicted, Ambiguity),
        Term is Risk + Ambiguity
    ), Terms),
    sum_list(Terms, EFE).

% The action with the least expected free energy
select_action(Beliefs, EFEs, Action) :-
    findall(EFE-A, (b_matrix(A, _, _), expected_free_energy(Beliefs, A, EFE)), Pairs),
    findall(EFE, member(EFE-_, Pairs), EFEs),
    keysort(Pairs, [_-Action|_]).

% One perception-action cycle; the predicted beliefs become the next prior.
step(Observation, Prior, VFE, EFEs, Action, Beliefs, NextPrior) :-
    update_beliefs(Observation, Prior, Beliefs),
    variational_free_energy(Observation, Prior, Beliefs, VFE),
    select_action(Beliefs, EFEs, Action),
    predict_beliefs(Beliefs, Action, NextPrior).

format_list(Values, Text) :-
    maplist([V, T]>>format(atom(T), '~4f', [V]), Values, Parts),
    atomic_list_concat(Parts, ', ', Joined),
    format(atom(Text), '[~w]', [Joined]).

run([], _, _).
run([Observation|Rest], Cycle, Prior) :-
    step(Observation, Prior, VFE, EFEs, Action, Beliefs, NextPrior),
    format_list(EFEs, EFEText),
    format_list(Beliefs, BeliefText),
    format('Cycle ~d: Observation=~d, VFE=~4f, EFE=~w, Action=~d, Beliefs=~w~n',
           [Cycle, Observation, VFE, EFEText, Action, BeliefText]),
    Next is Cycle + 1,
    run(Rest, Next, NextPrior).

demo :-
    writeln('Prolog Active Inference Demo'),
    d_vector(Prior),
    run([1, 2, 3, 1, 2], 1, Prior).
