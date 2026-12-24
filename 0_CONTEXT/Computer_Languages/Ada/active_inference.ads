--  Active Inference in Ada
--
--  Perception minimizes variational free energy and planning minimizes
--  expected free energy, as defined in ../FREE_ENERGY.md.

package Active_Inference is

    -- Configuration constants
    Num_States : constant := 4;
    Num_Observations : constant := 3;
    Num_Actions : constant := 2;

    -- Type definitions
    type Real is digits 15;
    subtype State_Type is Positive range 1..Num_States;
    subtype Observation_Type is Positive range 1..Num_Observations;
    subtype Action_Type is Positive range 1..Num_Actions;

    type Belief_Array is array(State_Type) of Real;
    type Action_Values is array(Action_Type) of Real;

    -- Active Inference Agent
    protected Agent is

        procedure Initialize;
        -- Set the prior over the first state

        procedure Step(Observation : Observation_Type;
                       Selected_Action : out Action_Type;
                       VFE : out Real;
                       EFE : out Action_Values);
        -- Complete perception-action cycle

        function Beliefs return Belief_Array;
        -- Current beliefs q(s)

    private
        Belief_State : Belief_Array := (others => 0.25);
        Prior : Belief_Array := (others => 0.25);
    end Agent;

end Active_Inference;
