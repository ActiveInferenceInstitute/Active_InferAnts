;;;; Active Inference Implementation in Common Lisp
;;;;
;;;; Perception minimizes variational free energy and planning minimizes
;;;; expected free energy, as defined in ../FREE_ENERGY.md.

(defstruct agent
  "Active Inference agent."
  (beliefs '(0.25d0 0.25d0 0.25d0 0.25d0))
  (prior '(0.25d0 0.25d0 0.25d0 0.25d0))
  ;; P(o|s), one row per observation
  (a '((0.8d0 0.1d0 0.1d0 0.3d0)
       (0.1d0 0.8d0 0.1d0 0.4d0)
       (0.1d0 0.1d0 0.8d0 0.3d0)))
  ;; Per action: probability of staying, and of moving to the next state
  (b '((0.9d0 0.1d0)
       (0.1d0 0.9d0)))
  ;; Log preferences over observations
  (c '(0.0d0 0.5d0 0.0d0)))

(defun sum (values) (reduce #'+ values))

(defun dot (xs ys) (sum (mapcar #'* xs ys)))

(defun likelihood (agent observation)
  (nth (1- observation) (agent-a agent)))

(defun update-beliefs (agent observation)
  "Set the exact posterior q(s) proportional to P(o|s) p(s)."
  (let* ((joint (mapcar #'* (likelihood agent observation) (agent-prior agent)))
         (total (sum joint)))
    (setf (agent-beliefs agent) (mapcar (lambda (p) (/ p total)) joint))))

(defun variational-free-energy (agent observation)
  "Perception: F = E_q[ln q(s) - ln p(s) - ln P(o|s)]."
  (sum (mapcar (lambda (q p l)
                 (if (plusp q) (* q (- (log q) (log p) (log l))) 0d0))
               (agent-beliefs agent)
               (agent-prior agent)
               (likelihood agent observation))))

(defun predict-beliefs (agent action)
  "Return q(s'|a)."
  (destructuring-bind (stay advance) (nth (1- action) (agent-b agent))
    (let ((beliefs (agent-beliefs agent)))
      (mapcar (lambda (q previous) (+ (* stay q) (* advance previous)))
              beliefs
              (append (last beliefs) (butlast beliefs))))))

(defun expected-free-energy (agent action)
  "Planning: G(a) = KL[q(o|a) || p(o)] + E_q(s'|a)[H[P(o|s')]]."
  (let ((predicted (predict-beliefs agent action))
        (log-norm (log (sum (mapcar #'exp (agent-c agent))))))
    (sum (mapcar (lambda (row preference)
                   (let* ((q-o (dot row predicted))
                          (risk (* q-o (- (log q-o) (- preference log-norm))))
                          (ambiguity (- (dot (mapcar (lambda (l) (* l (log l))) row)
                                             predicted))))
                     (+ risk ambiguity)))
                 (agent-a agent)
                 (agent-c agent)))))

(defun run-cycle (agent observation)
  "Run one perception-action cycle and return the VFE, the EFE per action and the
action. The predicted beliefs become the next prior."
  (update-beliefs agent observation)
  (let* ((vfe (variational-free-energy agent observation))
         (efe (loop for action from 1 to (length (agent-b agent))
                    collect (expected-free-energy agent action)))
         (action (1+ (position (reduce #'min efe) efe))))
    (setf (agent-prior agent) (predict-beliefs agent action))
    (values vfe efe action)))

(defun format-list (values)
  (format nil "[~{~,4f~^, ~}]" values))

(defun main ()
  "Run the Active Inference simulation."
  (format t "Common Lisp Active Inference Demo~%")
  (loop with agent = (make-agent)
        for observation in '(1 2 3 1 2)
        for cycle from 1
        do (multiple-value-bind (vfe efe action) (run-cycle agent observation)
             (format t "Cycle ~d: Observation=~d, VFE=~,4f, EFE=~a, Action=~d, Beliefs=~a~%"
                     cycle observation vfe (format-list efe) action
                     (format-list (agent-beliefs agent))))))

(main)
