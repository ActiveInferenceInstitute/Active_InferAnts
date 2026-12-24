-- |
-- Active inference on a discrete model. Perception minimizes variational free
-- energy and planning minimizes expected free energy, as defined in
-- FREE_ENERGY.md in the languages directory.
module ActiveInference.Core
    ( State
    , Observation
    , Action
    , Beliefs
    , GenerativeModel(..)
    , EFE(..)
    , nActions
    , normalize
    , entropy
    , updateBeliefs
    , predictBeliefs
    , variationalFreeEnergy
    , expectedFreeEnergy
    , referenceModel
    , antModel
    ) where

-- States, observations and actions count from 0.
type State = Int
type Observation = Int
type Action = Int

-- | One probability per state.
type Beliefs = [Double]

data GenerativeModel = GenerativeModel
    { likelihood :: [[Double]]     -- ^ A: P(o|s), one row per observation
    , transitions :: [[[Double]]]  -- ^ B: P(s'|s,a) by action, state, next state
    , preferences :: [Double]      -- ^ C: log preferences over observations, up to a constant
    , initialPrior :: Beliefs      -- ^ D: prior over the first state
    } deriving (Show, Eq)

-- | Expected free energy of an action: @expected = -(pragmatic + epistemic)@.
data EFE = EFE
    { expected :: !Double
    , pragmatic :: !Double  -- ^ Expected log preference
    , epistemic :: !Double  -- ^ Expected information gain about the state
    } deriving (Show, Eq)

nActions :: GenerativeModel -> Int
nActions = length . transitions

dot :: [Double] -> [Double] -> Double
dot xs ys = sum (zipWith (*) xs ys)

normalize :: [Double] -> [Double]
normalize xs = map (/ sum xs) xs

-- | Shannon entropy, in nats.
entropy :: [Double] -> Double
entropy ps = negate (sum [p * log p | p <- ps, p > 0])

-- | The exact posterior, q(s) = P(s|o), proportional to P(o|s) p(s).
updateBeliefs :: GenerativeModel -> Beliefs -> Observation -> Beliefs
updateBeliefs model prior o
    | sum joint > 0 = normalize joint
    | otherwise = error "The model gives this observation no probability"
  where
    joint = zipWith (*) (likelihood model !! o) prior

-- | Predicted beliefs after an action, q(s'|a).
predictBeliefs :: GenerativeModel -> Beliefs -> Action -> Beliefs
predictBeliefs model beliefs a =
    foldr1 (zipWith (+)) [map (q *) row | (q, row) <- zip beliefs (transitions model !! a)]

-- | Perception: F = E_q[ln q(s) - ln p(s) - ln P(o|s)] for the observation seen.
variationalFreeEnergy :: GenerativeModel -> Beliefs -> Beliefs -> Observation -> Double
variationalFreeEnergy model prior beliefs o =
    sum [ q * (log q - log p - log l)
        | (q, p, l) <- zip3 beliefs prior (likelihood model !! o), q > 0 ]

-- | Planning: G(a) = KL[q(o|a) || p(o)] + E_q(s'|a)[H[P(o|s')]].
expectedFreeEnergy :: GenerativeModel -> Beliefs -> Action -> EFE
expectedFreeEnergy model beliefs a = EFE (negate (value + gain)) value gain
  where
    predicted = predictBeliefs model beliefs a
    observed = map (`dot` predicted) (likelihood model)
    logNorm = log (sum (map exp (preferences model)))
    value = dot observed (map (subtract logNorm) (preferences model))
    columns = [map (!! s) (likelihood model) | s <- [0 .. length beliefs - 1]]
    gain = entropy observed - dot predicted (map entropy columns)

-- | The model of FREE_ENERGY.md: action 0 mostly stays in the state and action 1
-- mostly moves to the next one.
referenceModel :: GenerativeModel
referenceModel = GenerativeModel
    { likelihood =
        [ [0.8, 0.1, 0.1, 0.3]
        , [0.1, 0.8, 0.1, 0.4]
        , [0.1, 0.1, 0.8, 0.3]
        ]
    , transitions = map transition [0.9, 0.1]
    , preferences = [0, 0.5, 0]
    , initialPrior = replicate 4 0.25
    }
  where
    transition stay = [[probability stay from to | to <- [0 .. 3]] | from <- [0 .. 3 :: Int]]
    probability stay from to
        | to == from = stay
        | to == (from + 1) `mod` 4 = 1 - stay
        | otherwise = 0

-- | An ant's model of the colony: it is near food, a trail or the nest. It prefers
-- to see food; its four actions are steps to the north, east, south and west.
antModel :: GenerativeModel
antModel = GenerativeModel
    { likelihood =
        [ [0.8, 0.1, 0.1]
        , [0.1, 0.8, 0.1]
        , [0.1, 0.1, 0.8]
        ]
    , transitions =
        [ [[0.7, 0.2, 0.1], [0.3, 0.6, 0.1], [0.1, 0.3, 0.6]]
        , [[0.6, 0.3, 0.1], [0.4, 0.5, 0.1], [0.2, 0.3, 0.5]]
        , [[0.5, 0.3, 0.2], [0.3, 0.5, 0.2], [0.3, 0.3, 0.4]]
        , [[0.4, 0.4, 0.2], [0.2, 0.5, 0.3], [0.1, 0.4, 0.5]]
        ]
    , preferences = [1, 0.5, 0]
    , initialPrior = replicate 3 (1 / 3)
    }
