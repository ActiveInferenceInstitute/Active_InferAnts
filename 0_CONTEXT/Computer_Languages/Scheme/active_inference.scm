;; Active Inference Implementation in Scheme (R7RS)
;;
;; Perception minimizes variational free energy and planning minimizes expected
;; free energy, as defined in ../FREE_ENERGY.md.

(import (scheme base)
        (scheme write)
        (scheme inexact))

;; P(o|s), one row per observation
(define A '((0.8 0.1 0.1 0.3)
            (0.1 0.8 0.1 0.4)
            (0.1 0.1 0.8 0.3)))
;; Per action: probability of staying, and of moving to the next state
(define B '((0.9 0.1)
            (0.1 0.9)))
;; Log preferences over observations
(define C '(0.0 0.5 0.0))
;; Prior over the first state
(define D '(0.25 0.25 0.25 0.25))

(define (sum values) (apply + values))
(define (dot xs ys) (sum (map * xs ys)))
(define (likelihood obs) (list-ref A (- obs 1)))

;; Exact posterior q(s) proportional to P(o|s) p(s)
(define (update-beliefs prior obs)
  (let* ((joint (map * (likelihood obs) prior))
         (total (sum joint)))
    (map (lambda (p) (/ p total)) joint)))

;; Perception: F = E_q[ln q(s) - ln p(s) - ln P(o|s)]
(define (variational-free-energy beliefs prior obs)
  (sum (map (lambda (q p l)
              (if (> q 0) (* q (- (log q) (log p) (log l))) 0.0))
            beliefs prior (likelihood obs))))

;; The beliefs shifted by one state: the last state comes before the first.
(define (previous-states beliefs)
  (let ((reversed (reverse beliefs)))
    (cons (car reversed) (reverse (cdr reversed)))))

;; q(s'|a)
(define (predict-beliefs beliefs action)
  (let ((b (list-ref B (- action 1))))
    (map (lambda (q before) (+ (* (car b) q) (* (cadr b) before)))
         beliefs
         (previous-states beliefs))))

;; Planning: G(a) = KL[q(o|a) || p(o)] + E_q(s'|a)[H[P(o|s')]]
(define (expected-free-energy beliefs action)
  (let ((predicted (predict-beliefs beliefs action))
        (log-norm (log (sum (map exp C)))))
    (sum (map (lambda (row c)
                (let* ((q-o (dot row predicted))
                       (risk (* q-o (- (log q-o) (- c log-norm))))
                       (ambiguity (- (dot (map (lambda (l) (* l (log l))) row)
                                          predicted))))
                  (+ risk ambiguity)))
              A C))))

;; The 1-based position of the least value
(define (select-action efe)
  (let ((least (apply min efe)))
    (let loop ((rest efe) (action 1))
      (if (= (car rest) least) action (loop (cdr rest) (+ action 1))))))

;; A non-negative number with four decimals
(define (decimal value)
  (let* ((scaled (exact (round (* value 10000))))
         (digits (number->string (modulo scaled 10000))))
    (string-append (number->string (quotient scaled 10000)) "."
                   (make-string (- 4 (string-length digits)) #\0) digits)))

(define (format-list values)
  (let loop ((rest (cdr values)) (text (decimal (car values))))
    (if (null? rest)
        (string-append "[" text "]")
        (loop (cdr rest) (string-append text ", " (decimal (car rest)))))))

;; Main: the predicted beliefs become the next prior.
(display "Scheme Active Inference Demo\n")
(let loop ((observations '(1 2 3 1 2)) (cycle 1) (prior D))
  (if (pair? observations)
      (let* ((obs (car observations))
             (beliefs (update-beliefs prior obs))
             (efe (map (lambda (action) (expected-free-energy beliefs action)) '(1 2)))
             (action (select-action efe)))
        (for-each display
                  (list "Cycle " cycle ": Observation=" obs
                        ", VFE=" (decimal (variational-free-energy beliefs prior obs))
                        ", EFE=" (format-list efe)
                        ", Action=" action
                        ", Beliefs=" (format-list beliefs) "\n"))
        (loop (cdr observations) (+ cycle 1) (predict-beliefs beliefs action)))))
