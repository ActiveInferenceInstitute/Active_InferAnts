#lang racket

; Active Inference Implementation in Racket
;
; Perception minimizes variational free energy and planning minimizes expected
; free energy, as defined in ../FREE_ENERGY.md.

; a-matrix is P(o|s) by observation; b-matrix gives, per action, the probability
; of staying and of moving to the next state; c-vector holds log preferences.
(struct active-inference-agent (beliefs prior a-matrix b-matrix c-vector))

(define (create-agent)
  (active-inference-agent
   '(0.25 0.25 0.25 0.25)   ; beliefs
   '(0.25 0.25 0.25 0.25)   ; prior
   '((0.8 0.1 0.1 0.3)      ; a-matrix
     (0.1 0.8 0.1 0.4)
     (0.1 0.1 0.8 0.3))
   '((0.9 0.1)              ; b-matrix
     (0.1 0.9))
   '(0.0 0.5 0.0)))         ; c-vector

(define (sum values) (apply + values))

(define (likelihood-of agent observation)
  (list-ref (active-inference-agent-a-matrix agent) (sub1 observation)))

; Exact posterior q(s) proportional to P(o|s) p(s)
(define (update-beliefs agent observation)
  (define joint (map * (likelihood-of agent observation)
                     (active-inference-agent-prior agent)))
  (define total (sum joint))
  (map (λ (p) (/ p total)) joint))

; Perception: F = E_q[ln q(s) - ln p(s) - ln P(o|s)]
(define (calculate-variational-free-energy agent observation)
  (for/sum ([q (active-inference-agent-beliefs agent)]
            [p (active-inference-agent-prior agent)]
            [likelihood (likelihood-of agent observation)]
            #:when (> q 0))
    (* q (- (log q) (log p) (log likelihood)))))

; q(s'|a)
(define (predict-beliefs agent action)
  (match-define (list stay advance)
    (list-ref (active-inference-agent-b-matrix agent) (sub1 action)))
  (define beliefs (active-inference-agent-beliefs agent))
  (define previous (cons (last beliefs) (drop-right beliefs 1)))
  (map (λ (q before) (+ (* stay q) (* advance before))) beliefs previous))

; Planning: G(a) = KL[q(o|a) || p(o)] + E_q(s'|a)[H[P(o|s')]]
(define (calculate-expected-free-energy agent action)
  (define predicted (predict-beliefs agent action))
  (define c-vector (active-inference-agent-c-vector agent))
  (define log-norm (log (sum (map exp c-vector))))
  (for/sum ([row (active-inference-agent-a-matrix agent)] [c c-vector])
    (define q-o (sum (map * row predicted)))
    (define risk (* q-o (- (log q-o) (- c log-norm))))
    (define ambiguity (- (sum (map (λ (p q) (* q p (log p))) row predicted))))
    (+ risk ambiguity)))

; One perception-action cycle; the predicted beliefs become the next prior.
; Returns the agent after the cycle with its VFE, the EFE per action, and the action.
(define (step agent observation)
  (define updated
    (struct-copy active-inference-agent agent
                 [beliefs (update-beliefs agent observation)]))
  (define vfe (calculate-variational-free-energy updated observation))
  (define efe
    (for/list ([action (in-range 1 (add1 (length (active-inference-agent-b-matrix agent))))])
      (calculate-expected-free-energy updated action)))
  (define action (add1 (index-of efe (apply min efe))))
  (values (struct-copy active-inference-agent updated
                       [prior (predict-beliefs updated action)])
          vfe efe action))

(define (decimal v) (~r v #:precision '(= 4)))
(define (format-list values) (format "[~a]" (string-join (map decimal values) ", ")))

; Demo
(define (demo)
  (displayln "Racket Active Inference Demo")
  (for/fold ([agent (create-agent)] #:result (void))
            ([observation '(1 2 3 1 2)] [cycle (in-naturals 1)])
    (define-values (next vfe efe action) (step agent observation))
    (printf "Cycle ~a: Observation=~a, VFE=~a, EFE=~a, Action=~a, Beliefs=~a\n"
            cycle observation (decimal vfe) (format-list efe) action
            (format-list (active-inference-agent-beliefs next)))
    next))

(demo)
