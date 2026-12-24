      * Active Inference Implementation in COBOL
      * Perception minimizes variational free energy and planning
      * minimizes expected free energy: see ../FREE_ENERGY.md.

       IDENTIFICATION DIVISION.
       PROGRAM-ID. ACTIVE-INFERENCE.

       DATA DIVISION.
       WORKING-STORAGE SECTION.

       01 WS-N-STATES         PIC 9     VALUE 4.
       01 WS-N-OBS            PIC 9     VALUE 3.
       01 WS-N-ACTIONS        PIC 9     VALUE 2.
       01 WS-N-CYCLES         PIC 9     VALUE 5.

      * P(o|s), one row of four states per observation.
       01 WS-A-DATA           PIC X(24)
             VALUE "080101030108010401010803".
       01 WS-A-MATRIX REDEFINES WS-A-DATA.
          05 WS-A-ROW OCCURS 3 TIMES.
             10 WS-A           PIC 9V9 OCCURS 4 TIMES.
      * Per action, the probability of staying in a state;
      * otherwise the next state follows.
       01 WS-B-DATA           PIC X(4) VALUE "0901".
       01 WS-B-MATRIX REDEFINES WS-B-DATA.
          05 WS-STAY           PIC 9V9 OCCURS 2 TIMES.
      * Log preferences over observations.
       01 WS-C-DATA           PIC X(6) VALUE "000500".
       01 WS-C-VECTOR REDEFINES WS-C-DATA.
          05 WS-C              PIC 9V9 OCCURS 3 TIMES.
       01 WS-OBS-DATA         PIC X(5) VALUE "12312".
       01 WS-OBS-SEQUENCE REDEFINES WS-OBS-DATA.
          05 WS-OBS            PIC 9 OCCURS 5 TIMES.

       01 WS-BELIEFS.
          05 WS-BELIEF         COMP-2 OCCURS 4 TIMES.
       01 WS-PRIORS.
          05 WS-PRIOR          COMP-2 OCCURS 4 TIMES.
       01 WS-PREDICTIONS.
          05 WS-PREDICTED      COMP-2 OCCURS 4 TIMES.
       01 WS-EFES.
          05 WS-EFE            COMP-2 OCCURS 2 TIMES.

       01 WS-VFE              COMP-2.
       01 WS-TOTAL            COMP-2.
       01 WS-LOG-NORM         COMP-2.
       01 WS-Q-O              COMP-2.
       01 WS-RISK             COMP-2.
       01 WS-AMBIGUITY        COMP-2.
       01 WS-CYCLE            PIC 9.
       01 WS-O                PIC 9.
       01 WS-S                PIC 9.
       01 WS-PREVIOUS         PIC 9.
       01 WS-ACT              PIC 9.
       01 WS-ACTION           PIC 9.
       01 WS-VFE-OUT          PIC 9.9(4).
       01 WS-EFE-OUT.
          05 WS-EFE-TEXT       PIC 9.9(4) OCCURS 2 TIMES.
       01 WS-BELIEF-OUT.
          05 WS-BELIEF-TEXT    PIC 9.9(4) OCCURS 4 TIMES.

       PROCEDURE DIVISION.
       MAIN-PARAGRAPH.
           DISPLAY "COBOL Active Inference Demo"
           PERFORM VARYING WS-S FROM 1 BY 1 UNTIL WS-S > WS-N-STATES
               COMPUTE WS-PRIOR(WS-S) = 1 / WS-N-STATES
           END-PERFORM

           PERFORM VARYING WS-CYCLE FROM 1 BY 1
                   UNTIL WS-CYCLE > WS-N-CYCLES
               PERFORM UPDATE-BELIEFS
               PERFORM CALCULATE-VARIATIONAL-FREE-ENERGY
               PERFORM SELECT-ACTION
               PERFORM DISPLAY-CYCLE
      *        The predicted beliefs become the next prior.
               MOVE WS-ACTION TO WS-ACT
               PERFORM PREDICT-BELIEFS
               MOVE WS-PREDICTIONS TO WS-PRIORS
           END-PERFORM
           STOP RUN.

      * Exact posterior q(s) proportional to P(o|s) p(s)
       UPDATE-BELIEFS.
           MOVE WS-OBS(WS-CYCLE) TO WS-O
           MOVE 0 TO WS-TOTAL
           PERFORM VARYING WS-S FROM 1 BY 1 UNTIL WS-S > WS-N-STATES
               COMPUTE WS-BELIEF(WS-S) =
                       WS-A(WS-O, WS-S) * WS-PRIOR(WS-S)
               ADD WS-BELIEF(WS-S) TO WS-TOTAL
           END-PERFORM
           PERFORM VARYING WS-S FROM 1 BY 1 UNTIL WS-S > WS-N-STATES
               COMPUTE WS-BELIEF(WS-S) = WS-BELIEF(WS-S) / WS-TOTAL
           END-PERFORM.

      * Perception: F = E_q[ln q(s) - ln p(s) - ln P(o|s)]
       CALCULATE-VARIATIONAL-FREE-ENERGY.
           MOVE 0 TO WS-VFE
           PERFORM VARYING WS-S FROM 1 BY 1 UNTIL WS-S > WS-N-STATES
               IF WS-BELIEF(WS-S) > 0
                   COMPUTE WS-VFE = WS-VFE + WS-BELIEF(WS-S) *
                       (FUNCTION LOG(WS-BELIEF(WS-S))
                        - FUNCTION LOG(WS-PRIOR(WS-S))
                        - FUNCTION LOG(WS-A(WS-O, WS-S)))
               END-IF
           END-PERFORM.

      * q(s'|a) for action WS-ACT
       PREDICT-BELIEFS.
           MOVE WS-N-STATES TO WS-PREVIOUS
           PERFORM VARYING WS-S FROM 1 BY 1 UNTIL WS-S > WS-N-STATES
               COMPUTE WS-PREDICTED(WS-S) =
                       WS-STAY(WS-ACT) * WS-BELIEF(WS-S) +
                       (1 - WS-STAY(WS-ACT)) * WS-BELIEF(WS-PREVIOUS)
               MOVE WS-S TO WS-PREVIOUS
           END-PERFORM.

      * Planning: G(a) = KL[q(o|a) || p(o)] + E_q(s'|a)[H[P(o|s')]]
       CALCULATE-EXPECTED-FREE-ENERGY.
           PERFORM PREDICT-BELIEFS
           MOVE 0 TO WS-TOTAL WS-RISK WS-AMBIGUITY
           PERFORM VARYING WS-O FROM 1 BY 1 UNTIL WS-O > WS-N-OBS
               COMPUTE WS-TOTAL = WS-TOTAL + FUNCTION EXP(WS-C(WS-O))
           END-PERFORM
           COMPUTE WS-LOG-NORM = FUNCTION LOG(WS-TOTAL)
           PERFORM VARYING WS-O FROM 1 BY 1 UNTIL WS-O > WS-N-OBS
               MOVE 0 TO WS-Q-O
               PERFORM VARYING WS-S FROM 1 BY 1
                       UNTIL WS-S > WS-N-STATES
                   COMPUTE WS-Q-O = WS-Q-O +
                       WS-A(WS-O, WS-S) * WS-PREDICTED(WS-S)
                   COMPUTE WS-AMBIGUITY = WS-AMBIGUITY -
                       WS-PREDICTED(WS-S) * WS-A(WS-O, WS-S) *
                       FUNCTION LOG(WS-A(WS-O, WS-S))
               END-PERFORM
               COMPUTE WS-RISK = WS-RISK + WS-Q-O *
                   (FUNCTION LOG(WS-Q-O) - (WS-C(WS-O) - WS-LOG-NORM))
           END-PERFORM
           COMPUTE WS-EFE(WS-ACT) = WS-RISK + WS-AMBIGUITY.

       SELECT-ACTION.
           MOVE 1 TO WS-ACTION
           PERFORM VARYING WS-ACT FROM 1 BY 1
                   UNTIL WS-ACT > WS-N-ACTIONS
               PERFORM CALCULATE-EXPECTED-FREE-ENERGY
               IF WS-EFE(WS-ACT) < WS-EFE(WS-ACTION)
                   MOVE WS-ACT TO WS-ACTION
               END-IF
           END-PERFORM.

       DISPLAY-CYCLE.
           COMPUTE WS-VFE-OUT ROUNDED = WS-VFE
           PERFORM VARYING WS-ACT FROM 1 BY 1
                   UNTIL WS-ACT > WS-N-ACTIONS
               COMPUTE WS-EFE-TEXT(WS-ACT) ROUNDED = WS-EFE(WS-ACT)
           END-PERFORM
           PERFORM VARYING WS-S FROM 1 BY 1 UNTIL WS-S > WS-N-STATES
               COMPUTE WS-BELIEF-TEXT(WS-S) ROUNDED = WS-BELIEF(WS-S)
           END-PERFORM
           DISPLAY "Cycle " WS-CYCLE
                   ": Observation=" WS-OBS(WS-CYCLE)
                   ", VFE=" WS-VFE-OUT
                   ", EFE=[" WS-EFE-TEXT(1) ", " WS-EFE-TEXT(2)
                   "], Action=" WS-ACTION
                   ", Beliefs=[" WS-BELIEF-TEXT(1)
                   ", " WS-BELIEF-TEXT(2)
                   ", " WS-BELIEF-TEXT(3)
                   ", " WS-BELIEF-TEXT(4) "]".
