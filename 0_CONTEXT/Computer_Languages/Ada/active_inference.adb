with Ada.Numerics.Generic_Elementary_Functions;

package body Active_Inference is

    package Functions is new Ada.Numerics.Generic_Elementary_Functions(Real);
    use Functions;

    -- P(o|s)
    A_Matrix : constant array(Observation_Type, State_Type) of Real :=
        ((0.8, 0.1, 0.1, 0.3),
         (0.1, 0.8, 0.1, 0.4),
         (0.1, 0.1, 0.8, 0.3));
    -- Per action: probability of staying; otherwise the next state follows
    Stay : constant Action_Values := (0.9, 0.1);
    -- Log preferences over observations
    C_Vector : constant array(Observation_Type) of Real := (0.0, 0.5, 0.0);

    -- Exact posterior q(s) proportional to P(o|s) p(s)
    function Posterior(Prior : Belief_Array; Observation : Observation_Type)
        return Belief_Array
    is
        Result : Belief_Array;
        Total : Real := 0.0;
    begin
        for S in State_Type loop
            Result(S) := A_Matrix(Observation, S) * Prior(S);
            Total := Total + Result(S);
        end loop;
        for S in State_Type loop
            Result(S) := Result(S) / Total;
        end loop;
        return Result;
    end Posterior;

    -- Perception: F = E_q[ln q(s) - ln p(s) - ln P(o|s)]
    function Variational_Free_Energy(Beliefs, Prior : Belief_Array;
                                     Observation : Observation_Type) return Real
    is
        F : Real := 0.0;
    begin
        for S in State_Type loop
            if Beliefs(S) > 0.0 then
                F := F + Beliefs(S) * (Log(Beliefs(S)) - Log(Prior(S))
                    - Log(A_Matrix(Observation, S)));
            end if;
        end loop;
        return F;
    end Variational_Free_Energy;

    -- q(s'|a)
    function Predict(Beliefs : Belief_Array; Action : Action_Type) return Belief_Array is
        Result : Belief_Array;
        Previous : State_Type;
    begin
        for S in State_Type loop
            Previous := (if S = State_Type'First then State_Type'Last else S - 1);
            Result(S) := Stay(Action) * Beliefs(S) + (1.0 - Stay(Action)) * Beliefs(Previous);
        end loop;
        return Result;
    end Predict;

    -- Planning: G(a) = KL[q(o|a) || p(o)] + E_q(s'|a)[H[P(o|s')]]
    function Expected_Free_Energy(Beliefs : Belief_Array; Action : Action_Type)
        return Real
    is
        Predicted : constant Belief_Array := Predict(Beliefs, Action);
        Norm : Real := 0.0;
        Risk : Real := 0.0;
        Ambiguity : Real := 0.0;
        Q_O : Real;
    begin
        for O in Observation_Type loop
            Norm := Norm + Exp(C_Vector(O));
        end loop;
        for O in Observation_Type loop
            Q_O := 0.0;
            for S in State_Type loop
                Q_O := Q_O + A_Matrix(O, S) * Predicted(S);
                Ambiguity := Ambiguity
                    - Predicted(S) * A_Matrix(O, S) * Log(A_Matrix(O, S));
            end loop;
            Risk := Risk + Q_O * (Log(Q_O) - (C_Vector(O) - Log(Norm)));
        end loop;
        return Risk + Ambiguity;
    end Expected_Free_Energy;

    -- Active Inference Agent Implementation
    protected body Agent is

        procedure Initialize is
        begin
            Belief_State := (others => 1.0 / Real(Num_States));
            Prior := Belief_State;
        end Initialize;

        procedure Step(Observation : Observation_Type;
                       Selected_Action : out Action_Type;
                       VFE : out Real;
                       EFE : out Action_Values)
        is
            Best : Action_Type := Action_Type'First;
        begin
            Belief_State := Posterior(Prior, Observation);
            VFE := Variational_Free_Energy(Belief_State, Prior, Observation);
            for A in Action_Type loop
                EFE(A) := Expected_Free_Energy(Belief_State, A);
                if EFE(A) < EFE(Best) then
                    Best := A;
                end if;
            end loop;
            Selected_Action := Best;
            -- The predicted beliefs become the next prior.
            Prior := Predict(Belief_State, Best);
        end Step;

        function Beliefs return Belief_Array is
        begin
            return Belief_State;
        end Beliefs;

    end Agent;

end Active_Inference;
