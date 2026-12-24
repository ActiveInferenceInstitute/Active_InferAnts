-- | An ant colony on a grid, with food and pheromone trails.
module ActiveInference.Environment
    ( Position
    , Ant(..)
    , Colony(..)
    , createColony
    , stepColony
    ) where

import Data.List (mapAccumL)

import ActiveInference.Agent
import ActiveInference.Core

type Position = (Int, Int)

data Ant = Ant
    { agent :: Agent
    , position :: !Position
    , carryingFood :: !Bool
    }

data Colony = Colony
    { size :: !Int
    , food :: [Position]              -- ^ One entry per unit of food
    , trail :: [(Position, Double)]   -- ^ Pheromone laid by ants that carry food
    , ants :: [Ant]
    }

createColony :: Int -> Int -> Colony
createColony gridSize nAnts = Colony
    { size = gridSize
    , food = concatMap (replicate 10) [(1, 0), (gridSize - 2, 0), (3, gridSize - 2)]
    , trail = []
    , ants =
        [ Ant (createAgent antModel) (3 * i `mod` gridSize, 5 * i `mod` gridSize) False
        | i <- [1 .. nAnts] ]
    }

-- | Pheromone decays, then every ant observes, plans and moves in turn.
stepColony :: Colony -> Colony
stepColony colony = moved { ants = ants' }
  where
    decayed = colony { trail = [(p, 0.95 * level) | (p, level) <- trail colony, level > 0.05] }
    (moved, ants') = mapAccumL stepAnt decayed (ants colony)

stepAnt :: Colony -> Ant -> (Colony, Ant)
stepAnt colony ant = (colony { food = food', trail = trail' }, Ant agent' here (carryingFood ant || found))
  where
    (step, agent') = stepAgent (agent ant) (observe colony (position ant))
    here = move (size colony) (position ant) (chosen step)
    found = here `elem` food colony
    food' = if found then removeOne here (food colony) else food colony
    trail' = if carryingFood ant then (here, 1) : trail colony else trail colony

removeOne :: Eq a => a -> [a] -> [a]
removeOne x xs = takeWhile (/= x) xs ++ drop 1 (dropWhile (/= x) xs)

-- | 0: food nearby; 1: a trail nearby; 2: neither.
observe :: Colony -> Position -> Observation
observe colony (x, y)
    | any near (food colony) = 0
    | any (near . fst) (trail colony) = 1
    | otherwise = 2
  where
    near (px, py) = abs (px - x) <= 1 && abs (py - y) <= 1

move :: Int -> Position -> Action -> Position
move gridSize (x, y) action = case action of
    0 -> (x, max 0 (y - 1))
    1 -> (min (gridSize - 1) (x + 1), y)
    2 -> (x, min (gridSize - 1) (y + 1))
    _ -> (max 0 (x - 1), y)
