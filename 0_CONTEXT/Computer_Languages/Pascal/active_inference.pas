{ Active Inference Implementation in Pascal

  Perception minimizes variational free energy and planning minimizes expected
  free energy, as defined in ../FREE_ENERGY.md. }

program ActiveInferenceDemo;

const
  NumStates = 4;
  NumObservations = 3;
  NumActions = 2;
  NumCycles = 5;

type
  TBeliefsArray = array[1..NumStates] of Double;
  TActionArray = array[1..NumActions] of Double;

const
  { P(o|s), indexed observation, state }
  aMatrix: array[1..NumObservations, 1..NumStates] of Double = (
    (0.8, 0.1, 0.1, 0.3),
    (0.1, 0.8, 0.1, 0.4),
    (0.1, 0.1, 0.8, 0.3));
  { Per action: probability of staying, and of moving to the next state }
  bMatrix: array[1..NumActions, 1..2] of Double = (
    (0.9, 0.1),
    (0.1, 0.9));
  { Log preferences over observations }
  cVector: array[1..NumObservations] of Double = (0.0, 0.5, 0.0);
  observations: array[1..NumCycles] of Integer = (1, 2, 3, 1, 2);

var
  beliefs, prior: TBeliefsArray;

{ Exact posterior q(s) proportional to P(o|s) p(s) }
procedure UpdateBeliefs(observation: Integer);
var
  total: Double;
  s: Integer;
begin
  total := 0.0;
  for s := 1 to NumStates do begin
    beliefs[s] := aMatrix[observation, s] * prior[s];
    total := total + beliefs[s];
  end;
  for s := 1 to NumStates do
    beliefs[s] := beliefs[s] / total;
end;

{ Perception: F = E_q[ln q(s) - ln p(s) - ln P(o|s)] }
function CalculateVariationalFreeEnergy(observation: Integer): Double;
var
  vfe: Double;
  s: Integer;
begin
  vfe := 0.0;
  for s := 1 to NumStates do
    if beliefs[s] > 0.0 then
      vfe := vfe + beliefs[s] * (Ln(beliefs[s]) - Ln(prior[s])
        - Ln(aMatrix[observation, s]));
  CalculateVariationalFreeEnergy := vfe;
end;

{ q(s'|a) }
procedure PredictBeliefs(action: Integer; var predicted: TBeliefsArray);
var
  s, previous: Integer;
begin
  for s := 1 to NumStates do begin
    previous := (s + NumStates - 2) mod NumStates + 1;
    predicted[s] := bMatrix[action, 1] * beliefs[s]
      + bMatrix[action, 2] * beliefs[previous];
  end;
end;

{ Planning: G(a) = KL[q(o|a) || p(o)] + E_q(s'|a)[H[P(o|s')]] }
function CalculateExpectedFreeEnergy(action: Integer): Double;
var
  predicted: TBeliefsArray;
  norm, qO, risk, ambiguity: Double;
  o, s: Integer;
begin
  PredictBeliefs(action, predicted);
  norm := 0.0;
  for o := 1 to NumObservations do
    norm := norm + Exp(cVector[o]);
  risk := 0.0;
  ambiguity := 0.0;
  for o := 1 to NumObservations do begin
    qO := 0.0;
    for s := 1 to NumStates do begin
      qO := qO + aMatrix[o, s] * predicted[s];
      ambiguity := ambiguity - predicted[s] * aMatrix[o, s] * Ln(aMatrix[o, s]);
    end;
    risk := risk + qO * (Ln(qO) - (cVector[o] - Ln(norm)));
  end;
  CalculateExpectedFreeEnergy := risk + ambiguity;
end;

function SelectAction(var efe: TActionArray): Integer;
var
  action, best: Integer;
begin
  best := 1;
  for action := 1 to NumActions do begin
    efe[action] := CalculateExpectedFreeEnergy(action);
    if efe[action] < efe[best] then best := action;
  end;
  SelectAction := best;
end;

var
  cycle, action, i: Integer;
  vfe: Double;
  efe: TActionArray;

begin
  Writeln('Pascal Active Inference Demo');
  for i := 1 to NumStates do
    prior[i] := 1.0 / NumStates;

  for cycle := 1 to NumCycles do begin
    UpdateBeliefs(observations[cycle]);
    vfe := CalculateVariationalFreeEnergy(observations[cycle]);
    action := SelectAction(efe);

    Write('Cycle ', cycle, ': Observation=', observations[cycle],
      ', VFE=', vfe:0:4, ', EFE=[');
    for i := 1 to NumActions do begin
      if i > 1 then Write(', ');
      Write(efe[i]:0:4);
    end;
    Write('], Action=', action, ', Beliefs=[');
    for i := 1 to NumStates do begin
      if i > 1 then Write(', ');
      Write(beliefs[i]:0:4);
    end;
    Writeln(']');

    { The predicted beliefs become the next prior. }
    PredictBeliefs(action, prior);
  end;
end.
