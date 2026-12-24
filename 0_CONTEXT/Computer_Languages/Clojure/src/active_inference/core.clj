(ns active-inference.core
  "Active inference in Clojure. Perception minimizes variational free energy and
  planning minimizes expected free energy, as defined in ../FREE_ENERGY.md."
  (:require [clojure.string :as str]))

(def generative-model
  {:A [[0.8 0.1 0.1 0.3]    ; P(o|s), one row per observation
       [0.1 0.8 0.1 0.4]
       [0.1 0.1 0.8 0.3]]
   :B [[0.9 0.1]            ; per action: probability of staying, of advancing
       [0.1 0.9]]
   :C [0.0 0.5 0.0]         ; log preferences over observations
   :D [0.25 0.25 0.25 0.25]}) ; prior over the first state

(defn- ln [x] (Math/log x))
(defn- sum [xs] (reduce + xs))
(defn- dot [xs ys] (sum (map * xs ys)))

(defn update-beliefs
  "Exact posterior q(s) proportional to P(o|s) p(s)."
  [prior observation model]
  (let [joint (map * (nth (:A model) (dec observation)) prior)
        total (sum joint)]
    (mapv #(/ % total) joint)))

(defn calculate-variational-free-energy
  "Perception: F = E_q[ln q(s) - ln p(s) - ln P(o|s)]."
  [beliefs prior observation model]
  (sum (map (fn [q p likelihood]
              (if (pos? q) (* q (- (ln q) (ln p) (ln likelihood))) 0.0))
            beliefs prior (nth (:A model) (dec observation)))))

(defn predict-beliefs
  "q(s'|a)."
  [beliefs action model]
  (let [[stay advance] (nth (:B model) (dec action))]
    (mapv (fn [q previous] (+ (* stay q) (* advance previous)))
          beliefs
          (cons (last beliefs) (butlast beliefs)))))

(defn calculate-expected-free-energy
  "Planning: G(a) = KL[q(o|a) || p(o)] + E_q(s'|a)[H[P(o|s')]]."
  [beliefs action model]
  (let [predicted (predict-beliefs beliefs action model)
        log-norm (ln (sum (map #(Math/exp %) (:C model))))]
    (sum (map (fn [row preference]
                (let [q-o (dot row predicted)
                      risk (* q-o (- (ln q-o) (- preference log-norm)))
                      ambiguity (- (dot (map #(* % (ln %)) row) predicted))]
                  (+ risk ambiguity)))
              (:A model) (:C model)))))

(defn perception-action-cycle
  "Run one cycle. The predicted beliefs become the next prior."
  [prior observation model]
  (let [beliefs (update-beliefs prior observation model)
        actions (range 1 (inc (count (:B model))))
        efe (mapv #(calculate-expected-free-energy beliefs % model) actions)
        action (inc (.indexOf ^java.util.List efe (apply min efe)))]
    {:vfe (calculate-variational-free-energy beliefs prior observation model)
     :efe efe
     :action action
     :beliefs beliefs
     :prior (predict-beliefs beliefs action model)}))

(defn- format-list [values]
  (str "[" (str/join ", " (map #(format "%.4f" %) values)) "]"))

(defn run-simulation
  "Run the agent through a sequence of observations."
  [observations]
  (reduce (fn [prior [cycle observation]]
            (let [{:keys [vfe efe action beliefs prior]}
                  (perception-action-cycle prior observation generative-model)]
              (println (format "Cycle %d: Observation=%d, VFE=%.4f, EFE=%s, Action=%d, Beliefs=%s"
                               cycle observation vfe (format-list efe) action
                               (format-list beliefs)))
              prior))
          (:D generative-model)
          (map vector (iterate inc 1) observations)))

(defn -main
  "Main entry point for the application"
  [& _args]
  (println "Clojure Active Inference Demo")
  (run-simulation [1 2 3 1 2]))
