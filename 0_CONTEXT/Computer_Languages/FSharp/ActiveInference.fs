// Active Inference Implementation in F#
//
// Perception minimizes variational free energy and planning minimizes expected
// free energy, as defined in ../FREE_ENERGY.md.

module ActiveInference

/// aMatrix is P(o|s), one row per observation. bMatrix gives, per action, the
/// probability of staying and of moving to the next state. cVector holds log
/// preferences over observations.
type ActiveInferenceAgent =
    { Beliefs: float array
      Prior: float array
      AMatrix: float array array
      BMatrix: (float * float) array
      CVector: float array }

    /// Exact posterior q(s) proportional to P(o|s) p(s)
    member this.UpdateBeliefs(observation: int) =
        let joint = Array.map2 (*) this.AMatrix.[observation - 1] this.Prior
        let total = Array.sum joint
        { this with Beliefs = Array.map (fun p -> p / total) joint }

    /// Perception: F = E_q[ln q(s) - ln p(s) - ln P(o|s)]
    member this.CalculateVariationalFreeEnergy(observation: int) =
        Array.map3 (fun q p likelihood ->
            if q > 0.0 then q * (log q - log p - log likelihood) else 0.0)
            this.Beliefs this.Prior this.AMatrix.[observation - 1]
        |> Array.sum

    /// q(s'|a)
    member this.PredictBeliefs(action: int) =
        let stay, advance = this.BMatrix.[action - 1]
        let n = this.Beliefs.Length
        this.Beliefs
        |> Array.mapi (fun s q -> stay * q + advance * this.Beliefs.[(s + n - 1) % n])

    /// Planning: G(a) = KL[q(o|a) || p(o)] + E_q(s'|a)[H[P(o|s')]]
    member this.CalculateExpectedFreeEnergy(action: int) =
        let predicted = this.PredictBeliefs action
        let logNorm = log (Array.sumBy exp this.CVector)
        Array.map2 (fun row preference ->
            let qO = Array.sum (Array.map2 (*) row predicted)
            let risk = qO * (log qO - (preference - logNorm))
            let ambiguity =
                -(Array.sum (Array.map2 (fun p q -> q * p * log p) row predicted))
            risk + ambiguity)
            this.AMatrix this.CVector
        |> Array.sum

    /// One perception-action cycle; the predicted beliefs become the next prior.
    member this.Step(observation: int) =
        let updated = this.UpdateBeliefs observation
        let vfe = updated.CalculateVariationalFreeEnergy observation
        let efe =
            [| for action in 1 .. this.BMatrix.Length ->
                 updated.CalculateExpectedFreeEnergy action |]
        let action = Array.findIndex ((=) (Array.min efe)) efe + 1
        { updated with Prior = updated.PredictBeliefs action }, vfe, efe, action

let formatList (values: float array) =
    values |> Array.map (sprintf "%.4f") |> String.concat ", " |> sprintf "[%s]"

[<EntryPoint>]
let main _ =
    let agent =
        { Beliefs = Array.create 4 0.25
          Prior = Array.create 4 0.25
          AMatrix =
            [| [| 0.8; 0.1; 0.1; 0.3 |]
               [| 0.1; 0.8; 0.1; 0.4 |]
               [| 0.1; 0.1; 0.8; 0.3 |] |]
          BMatrix = [| (0.9, 0.1); (0.1, 0.9) |]
          CVector = [| 0.0; 0.5; 0.0 |] }

    printfn "F# Active Inference Demo"

    [ 1; 2; 3; 1; 2 ]
    |> List.indexed
    |> List.fold (fun (current: ActiveInferenceAgent) (i, observation) ->
        let next, vfe, efe, action = current.Step observation
        printfn "Cycle %d: Observation=%d, VFE=%.4f, EFE=%s, Action=%d, Beliefs=%s"
            (i + 1) observation vfe (formatList efe) action (formatList next.Beliefs)
        next) agent
    |> ignore
    0
