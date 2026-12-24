with Active_Inference; use Active_Inference;
with Ada.Text_IO; use Ada.Text_IO;

procedure Demo is
    package Real_IO is new Ada.Text_IO.Float_IO(Real);

    Observations : constant array(1..5) of Observation_Type := (1, 2, 3, 1, 2);
    Selected_Action : Action_Type;
    VFE : Real;
    EFE : Action_Values;
    Beliefs : Belief_Array;

    procedure Put_Real(Value : Real) is
    begin
        Real_IO.Put(Value, Fore => 1, Aft => 4, Exp => 0);
    end Put_Real;

    function Image(Value : Integer) return String is
        Text : constant String := Integer'Image(Value);
    begin
        return Text(Text'First + 1 .. Text'Last);
    end Image;
begin
    Put_Line("Ada Active Inference Demo");
    Agent.Initialize;

    for Cycle in Observations'Range loop
        Agent.Step(Observations(Cycle), Selected_Action, VFE, EFE);
        Beliefs := Agent.Beliefs;

        Put("Cycle " & Image(Cycle) & ": Observation=" & Image(Observations(Cycle)) & ", VFE=");
        Put_Real(VFE);
        Put(", EFE=[");
        for A in EFE'Range loop
            if A > EFE'First then
                Put(", ");
            end if;
            Put_Real(EFE(A));
        end loop;
        Put("], Action=" & Image(Selected_Action) & ", Beliefs=[");
        for S in Beliefs'Range loop
            if S > Beliefs'First then
                Put(", ");
            end if;
            Put_Real(Beliefs(S));
        end loop;
        Put_Line("]");
    end loop;
end Demo;
