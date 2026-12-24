module Main (main) where

import Data.List (intercalate, mapAccumL)
import System.IO (hSetEncoding, stdout, utf8)
import Text.Printf (printf)

import ActiveInference.Agent
import ActiveInference.Core
import ActiveInference.Environment

main :: IO ()
main = do
    hSetEncoding stdout utf8
    runReferenceCheck
    runAntColonyDemo

formatList :: [Double] -> String
formatList values = "[" ++ intercalate ", " (map (printf "%.4f") values) ++ "]"

-- | Run the agent on the model of FREE_ENERGY.md. Observations and actions are
-- printed counting from 1.
runReferenceCheck :: IO ()
runReferenceCheck = do
    putStrLn "Reference check (see FREE_ENERGY.md):"
    let next agent' o = let (step, after) = stepAgent agent' o in (after, step)
        (_, steps) = mapAccumL next (createAgent referenceModel) [0, 1, 2, 0, 1]
    mapM_ report (zip [1 :: Int ..] steps)
  where
    report (cycleNumber, step) =
        printf "Cycle %d: Observation=%d, VFE=%.4f, EFE=%s, Action=%d, Beliefs=%s\n"
            cycleNumber (observed step + 1) (freeEnergy step)
            (formatList (map expected (efes step))) (chosen step + 1)
            (formatList (posterior step))

runAntColonyDemo :: IO ()
runAntColonyDemo = do
    putStrLn "\n🐜 Haskell Ant Colony Demo"
    mapM_ report [10, 20 .. 50]
    mapM_ (printf "  Average variational free energy: %.3f\n" . averageFreeEnergy . agent)
        (ants (colonies !! 50))
  where
    colonies = iterate stepColony (createColony 8 5)
    report n = do
        let colony = colonies !! n
        printf "Step %d: food left=%d, ants carrying food=%d\n"
            n (length (food colony)) (length (filter carryingFood (ants colony)))
