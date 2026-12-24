%% Active Inference Implementation in Erlang
%%
%% Perception minimizes variational free energy and planning minimizes expected
%% free energy, as defined in ../FREE_ENERGY.md. The agent is a process.
-module(active_inference).
-export([start/0, step/2, demo/0]).

-record(state, {
    beliefs = [0.25, 0.25, 0.25, 0.25],
    prior = [0.25, 0.25, 0.25, 0.25],
    %% P(o|s), one row per observation
    a_matrix = [[0.8, 0.1, 0.1, 0.3],
                [0.1, 0.8, 0.1, 0.4],
                [0.1, 0.1, 0.8, 0.3]],
    %% Per action: probability of staying, and of moving to the next state
    b_matrix = [{0.9, 0.1}, {0.1, 0.9}],
    %% Log preferences over observations
    c_vector = [0.0, 0.5, 0.0]
}).

start() ->
    spawn(fun() -> loop(#state{}) end).

%% Run one perception-action cycle: {VFE, EFE per action, action, beliefs}.
step(Pid, Observation) ->
    Ref = make_ref(),
    Pid ! {step, Observation, self(), Ref},
    receive
        {Ref, Result} -> Result
    end.

loop(State) ->
    receive
        {step, Observation, From, Ref} ->
            Beliefs = update_beliefs(State, Observation),
            Updated = State#state{beliefs = Beliefs},
            VFE = variational_free_energy(Updated, Observation),
            {EFE, Action} = select_action(Updated),
            From ! {Ref, {VFE, EFE, Action, Beliefs}},
            %% The predicted beliefs become the next prior.
            loop(Updated#state{prior = predict_beliefs(Updated, Action)});
        stop ->
            ok
    end.

dot(Xs, Ys) ->
    lists:sum(lists:zipwith(fun(X, Y) -> X * Y end, Xs, Ys)).

%% Exact posterior q(s) proportional to P(o|s) p(s)
update_beliefs(#state{a_matrix = A, prior = Prior}, Observation) ->
    Joint = lists:zipwith(fun(L, P) -> L * P end, lists:nth(Observation, A), Prior),
    Total = lists:sum(Joint),
    [P / Total || P <- Joint].

%% Perception: F = E_q[ln q(s) - ln p(s) - ln P(o|s)]
variational_free_energy(#state{beliefs = Q, prior = Prior, a_matrix = A}, Observation) ->
    lists:sum([B * (math:log(B) - math:log(P) - math:log(L))
               || {B, P, L} <- lists:zip3(Q, Prior, lists:nth(Observation, A)), B > 0]).

%% q(s'|a)
predict_beliefs(#state{beliefs = Q, b_matrix = B}, Action) ->
    {Stay, Advance} = lists:nth(Action, B),
    Previous = [lists:last(Q) | lists:droplast(Q)],
    lists:zipwith(fun(S, P) -> Stay * S + Advance * P end, Q, Previous).

%% Planning: G(a) = KL[q(o|a) || p(o)] + E_q(s'|a)[H[P(o|s')]]
expected_free_energy(#state{a_matrix = A, c_vector = C} = State, Action) ->
    Predicted = predict_beliefs(State, Action),
    LogNorm = math:log(lists:sum([math:exp(X) || X <- C])),
    Terms = lists:zipwith(
        fun(Row, Preference) ->
            QO = dot(Row, Predicted),
            Risk = QO * (math:log(QO) - (Preference - LogNorm)),
            Ambiguity = -dot([L * math:log(L) || L <- Row], Predicted),
            Risk + Ambiguity
        end, A, C),
    lists:sum(Terms).

select_action(#state{b_matrix = B} = State) ->
    Actions = lists:seq(1, length(B)),
    EFE = [expected_free_energy(State, Action) || Action <- Actions],
    {_, Best} = lists:min(lists:zip(EFE, Actions)),
    {EFE, Best}.

format_list(Values) ->
    ["[", lists:join(", ", [io_lib:format("~.4f", [V]) || V <- Values]), "]"].

demo() ->
    io:format("Erlang Active Inference Demo~n"),
    Pid = start(),
    Observations = [1, 2, 3, 1, 2],
    lists:foreach(fun({Cycle, Observation}) ->
        {VFE, EFE, Action, Beliefs} = step(Pid, Observation),
        io:format("Cycle ~p: Observation=~p, VFE=~.4f, EFE=~s, Action=~p, Beliefs=~s~n",
                  [Cycle, Observation, VFE, format_list(EFE), Action, format_list(Beliefs)])
    end, lists:zip(lists:seq(1, length(Observations)), Observations)),
    Pid ! stop.
