(* Active Inference Implementation in OCaml

   Perception minimizes variational free energy and planning minimizes expected
   free energy, as defined in ../FREE_ENERGY.md. *)

type active_inference_agent = {
  mutable beliefs : float array;
  mutable prior : float array;
  a_matrix : float array array;  (* P(o|s), indexed observation, state *)
  b_matrix : float array array;  (* per action: probability of staying, advancing *)
  c_vector : float array;        (* log preferences over observations *)
}

let create_agent () = {
  beliefs = [|0.25; 0.25; 0.25; 0.25|];
  prior = [|0.25; 0.25; 0.25; 0.25|];
  a_matrix = [|
    [|0.8; 0.1; 0.1; 0.3|];
    [|0.1; 0.8; 0.1; 0.4|];
    [|0.1; 0.1; 0.8; 0.3|]
  |];
  b_matrix = [|
    [|0.9; 0.1|];
    [|0.1; 0.9|]
  |];
  c_vector = [|0.0; 0.5; 0.0|];
}

let sum = Array.fold_left (+.) 0.0

(* Exact posterior q(s) proportional to P(o|s) p(s) *)
let update_beliefs agent observation =
  let joint = Array.map2 ( *. ) agent.a_matrix.(observation - 1) agent.prior in
  let total = sum joint in
  agent.beliefs <- Array.map (fun p -> p /. total) joint

(* Perception: F = E_q[ln q(s) - ln p(s) - ln P(o|s)] *)
let calculate_variational_free_energy agent observation =
  sum (Array.mapi (fun s q ->
    if q > 0.0 then
      q *. (log q -. log agent.prior.(s) -. log agent.a_matrix.(observation - 1).(s))
    else 0.0
  ) agent.beliefs)

(* q(s'|a) *)
let predict_beliefs agent action =
  let b = agent.b_matrix.(action - 1) in
  let n = Array.length agent.beliefs in
  Array.mapi (fun s q ->
    b.(0) *. q +. b.(1) *. agent.beliefs.((s + n - 1) mod n)
  ) agent.beliefs

(* Planning: G(a) = KL[q(o|a) || p(o)] + E_q(s'|a)[H[P(o|s')]] *)
let calculate_expected_free_energy agent action =
  let predicted = predict_beliefs agent action in
  let log_norm = log (sum (Array.map exp agent.c_vector)) in
  let risk = sum (Array.mapi (fun o row ->
    let q_o = sum (Array.map2 ( *. ) row predicted) in
    q_o *. (log q_o -. (agent.c_vector.(o) -. log_norm))
  ) agent.a_matrix) in
  let ambiguity = sum (Array.map (fun row ->
    sum (Array.map2 (fun p q -> -. q *. p *. log p) row predicted)
  ) agent.a_matrix) in
  risk +. ambiguity

(* One perception-action cycle; the predicted beliefs become the next prior. *)
let step agent observation =
  update_beliefs agent observation;
  let vfe = calculate_variational_free_energy agent observation in
  let efe = Array.init (Array.length agent.b_matrix)
      (fun a -> calculate_expected_free_energy agent (a + 1)) in
  let best = ref 0 in
  Array.iteri (fun a g -> if g < efe.(!best) then best := a) efe;
  let action = !best + 1 in
  agent.prior <- predict_beliefs agent action;
  (vfe, efe, action)

let format_list values =
  "[" ^ String.concat ", "
    (Array.to_list (Array.map (Printf.sprintf "%.4f") values)) ^ "]"

(* Demo *)
let () =
  print_endline "OCaml Active Inference Demo";
  let agent = create_agent () in
  List.iteri (fun i observation ->
    let (vfe, efe, action) = step agent observation in
    Printf.printf "Cycle %d: Observation=%d, VFE=%.4f, EFE=%s, Action=%d, Beliefs=%s\n"
      (i + 1) observation vfe (format_list efe) action (format_list agent.beliefs)
  ) [1; 2; 3; 1; 2]
