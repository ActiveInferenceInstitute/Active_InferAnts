-- | An active inference agent: the state it keeps between observations.
module ActiveInference.Agent
    ( Agent(..)
    , Step(..)
    , createAgent
    , stepAgent
    , averageFreeEnergy
    ) where

import Data.List (minimumBy)
import Data.Ord (comparing)

import ActiveInference.Core

-- | What one perception-action cycle produced.
data Step = Step
    { observed :: !Observation
    , freeEnergy :: !Double   -- ^ Variational free energy
    , efes :: [EFE]           -- ^ Expected free energy of each action
    , chosen :: !Action
    , posterior :: Beliefs
    } deriving (Show)

data Agent = Agent
    { model :: GenerativeModel
    , prior :: Beliefs        -- ^ Prior for the next belief update
    , history :: [Step]       -- ^ Latest first
    } deriving (Show)

createAgent :: GenerativeModel -> Agent
createAgent m = Agent { model = m, prior = initialPrior m, history = [] }

-- | One perception-action cycle. The predicted beliefs become the next prior.
stepAgent :: Agent -> Observation -> (Step, Agent)
stepAgent agent o = (step, agent { prior = predictBeliefs m beliefs action, history = step : history agent })
  where
    m = model agent
    beliefs = updateBeliefs m (prior agent) o
    scores = map (expectedFreeEnergy m beliefs) [0 .. nActions m - 1]
    action = fst (minimumBy (comparing (expected . snd)) (zip [0 ..] scores))
    step = Step
        { observed = o
        , freeEnergy = variationalFreeEnergy m (prior agent) beliefs o
        , efes = scores
        , chosen = action
        , posterior = beliefs
        }

averageFreeEnergy :: Agent -> Double
averageFreeEnergy agent = case history agent of
    [] -> 0
    steps -> sum (map freeEnergy steps) / fromIntegral (length steps)
