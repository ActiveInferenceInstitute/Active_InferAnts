-- Active Inference Implementation in SQLite
--
-- Perception minimizes variational free energy and planning minimizes expected
-- free energy, as defined in ../FREE_ENERGY.md. Inserting an observation runs one
-- perception-action cycle through a trigger. Needs SQLite 3.35 or later, built
-- with its math functions: LN is the natural logarithm, LOG would be base 10.

-- A: P(o|s)
CREATE TABLE Likelihood (
    observation INTEGER NOT NULL,
    state INTEGER NOT NULL,
    probability REAL NOT NULL,
    PRIMARY KEY (observation, state)
);
INSERT INTO Likelihood VALUES
(1, 1, 0.8), (1, 2, 0.1), (1, 3, 0.1), (1, 4, 0.3),
(2, 1, 0.1), (2, 2, 0.8), (2, 3, 0.1), (2, 4, 0.4),
(3, 1, 0.1), (3, 2, 0.1), (3, 3, 0.8), (3, 4, 0.3);

-- B: P(s'|s,a). Action 1 mostly stays; action 2 mostly moves to the next state.
CREATE TABLE Transition (
    action INTEGER NOT NULL,
    from_state INTEGER NOT NULL,
    to_state INTEGER NOT NULL,
    probability REAL NOT NULL,
    PRIMARY KEY (action, from_state, to_state)
);
INSERT INTO Transition VALUES
(1, 1, 1, 0.9), (1, 1, 2, 0.1), (1, 2, 2, 0.9), (1, 2, 3, 0.1),
(1, 3, 3, 0.9), (1, 3, 4, 0.1), (1, 4, 4, 0.9), (1, 4, 1, 0.1),
(2, 1, 1, 0.1), (2, 1, 2, 0.9), (2, 2, 2, 0.1), (2, 2, 3, 0.9),
(2, 3, 3, 0.1), (2, 3, 4, 0.9), (2, 4, 4, 0.1), (2, 4, 1, 0.9);

-- C: log preferences over observations, up to a constant
CREATE TABLE Preference (
    observation INTEGER PRIMARY KEY,
    log_preference REAL NOT NULL
);
INSERT INTO Preference VALUES (1, 0.0), (2, 0.5), (3, 0.0);

-- What the agent sees, and what it infers and decides at each cycle
CREATE TABLE Cycle (
    cycle INTEGER PRIMARY KEY,
    observation INTEGER NOT NULL,
    vfe REAL,
    action INTEGER
);
CREATE TABLE Prior (
    cycle INTEGER NOT NULL,
    state INTEGER NOT NULL,
    probability REAL NOT NULL,
    PRIMARY KEY (cycle, state)
);
CREATE TABLE Belief (
    cycle INTEGER NOT NULL,
    state INTEGER NOT NULL,
    probability REAL NOT NULL,
    PRIMARY KEY (cycle, state)
);

-- D: prior over the first state
INSERT INTO Prior VALUES (1, 1, 0.25), (1, 2, 0.25), (1, 3, 0.25), (1, 4, 0.25);

-- q(s'|a)
CREATE VIEW PredictedBelief AS
SELECT b.cycle, t.action, t.to_state AS state, SUM(t.probability * b.probability) AS probability
FROM Belief b
JOIN Transition t ON t.from_state = b.state
GROUP BY b.cycle, t.action, t.to_state;

-- Planning: G(a) = KL[q(o|a) || p(o)] + E_q(s'|a)[H[P(o|s')]]
CREATE VIEW ExpectedFreeEnergy AS
WITH predicted_observation AS (
    SELECT p.cycle, p.action, l.observation,
           SUM(l.probability * p.probability) AS probability,
           -SUM(p.probability * l.probability * LN(l.probability)) AS ambiguity
    FROM PredictedBelief p
    JOIN Likelihood l ON l.state = p.state
    GROUP BY p.cycle, p.action, l.observation
)
SELECT o.cycle, o.action,
       SUM(o.probability * (LN(o.probability) - c.log_preference
           + (SELECT LN(SUM(EXP(log_preference))) FROM Preference))
           + o.ambiguity) AS efe
FROM predicted_observation o
JOIN Preference c ON c.observation = o.observation
GROUP BY o.cycle, o.action;

CREATE TRIGGER PerceptionActionCycle AFTER INSERT ON Cycle
BEGIN
    -- Exact posterior q(s) proportional to P(o|s) p(s)
    INSERT INTO Belief
    SELECT NEW.cycle, p.state, l.probability * p.probability / (
        SELECT SUM(l2.probability * p2.probability)
        FROM Prior p2
        JOIN Likelihood l2 ON l2.state = p2.state AND l2.observation = NEW.observation
        WHERE p2.cycle = NEW.cycle)
    FROM Prior p
    JOIN Likelihood l ON l.state = p.state AND l.observation = NEW.observation
    WHERE p.cycle = NEW.cycle;

    -- Perception: F = E_q[ln q(s) - ln p(s) - ln P(o|s)]
    UPDATE Cycle SET
        vfe = (
            SELECT SUM(q.probability * (LN(q.probability) - LN(p.probability) - LN(l.probability)))
            FROM Belief q
            JOIN Prior p ON p.cycle = q.cycle AND p.state = q.state
            JOIN Likelihood l ON l.state = q.state AND l.observation = NEW.observation
            WHERE q.cycle = NEW.cycle AND q.probability > 0),
        action = (
            SELECT action FROM ExpectedFreeEnergy
            WHERE cycle = NEW.cycle ORDER BY efe, action LIMIT 1)
    WHERE cycle = NEW.cycle;

    -- The predicted beliefs become the next prior.
    INSERT INTO Prior
    SELECT NEW.cycle + 1, state, probability
    FROM PredictedBelief
    WHERE cycle = NEW.cycle
      AND action = (SELECT action FROM Cycle WHERE cycle = NEW.cycle);
END;

INSERT INTO Cycle (cycle, observation) VALUES (1, 1);
INSERT INTO Cycle (cycle, observation) VALUES (2, 2);
INSERT INTO Cycle (cycle, observation) VALUES (3, 3);
INSERT INTO Cycle (cycle, observation) VALUES (4, 1);
INSERT INTO Cycle (cycle, observation) VALUES (5, 2);

SELECT 'SQL Active Inference Demo';
SELECT printf('Cycle %d: Observation=%d, VFE=%.4f, EFE=[%s], Action=%d, Beliefs=[%s]',
    c.cycle, c.observation, c.vfe,
    (SELECT GROUP_CONCAT(printf('%.4f', efe), ', ')
     FROM (SELECT efe FROM ExpectedFreeEnergy WHERE cycle = c.cycle ORDER BY action)),
    c.action,
    (SELECT GROUP_CONCAT(printf('%.4f', probability), ', ')
     FROM (SELECT probability FROM Belief WHERE cycle = c.cycle ORDER BY state)))
FROM Cycle c
ORDER BY c.cycle;
