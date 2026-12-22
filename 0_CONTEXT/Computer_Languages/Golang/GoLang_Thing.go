package main

import (
	"fmt"
	"log"
	"math/rand"
)

// BayesianGraph represents the Bayesian network of perception-action cycles, encapsulating the Markov Blanket components.
type BayesianGraph struct {
	ExternalStates map[string]float64 // External states probabilities
	ActionStates   map[string]float64 // Action states probabilities
	SenseStates    map[string]float64 // Sense states probabilities
	InternalStates map[string]float64 // Internal states probabilities
}

// Agent states, perceptions, and actions are defined as constants for improved type safety and readability.
const (
	StateIdle          = "idle"
	StateProcessing    = "processing"
	StateActing        = "acting"
	PerceptionSignal   = "signal_detected"
	PerceptionObstacle = "obstacle_detected"
	PerceptionClear    = "path_clear"
	ActionWait         = "wait"
	ActionMove         = "move"
	ActionInteract     = "interact"
)

var (
	states      = []string{StateIdle, StateProcessing, StateActing}
	perceptions = []string{PerceptionSignal, PerceptionObstacle, PerceptionClear}
	actions     = []string{ActionWait, ActionMove, ActionInteract}

	// Mapping each state to its corresponding Bayesian graph components.
	agentGraphs = map[string]BayesianGraph{
		StateIdle: {
			ExternalStates: map[string]float64{PerceptionSignal: 0.2, PerceptionObstacle: 0.1, PerceptionClear: 0.7},
			ActionStates:   map[string]float64{ActionWait: 0.7, ActionMove: 0.2, ActionInteract: 0.1},
			SenseStates:    map[string]float64{StateProcessing: 0.3, StateActing: 0.1, StateIdle: 0.6},
			InternalStates: map[string]float64{StateIdle: 0.9, StateProcessing: 0.1},
		},
		StateProcessing: {
			ExternalStates: map[string]float64{PerceptionSignal: 0.6, PerceptionObstacle: 0.1, PerceptionClear: 0.3},
			ActionStates:   map[string]float64{ActionWait: 0.1, ActionMove: 0.4, ActionInteract: 0.5},
			SenseStates:    map[string]float64{StateProcessing: 0.5, StateActing: 0.4, StateIdle: 0.1},
			InternalStates: map[string]float64{StateProcessing: 0.8, StateActing: 0.2},
		},
		StateActing: {
			ExternalStates: map[string]float64{PerceptionSignal: 0.1, PerceptionObstacle: 0.8, PerceptionClear: 0.1},
			ActionStates:   map[string]float64{ActionWait: 0.1, ActionMove: 0.7, ActionInteract: 0.2},
			SenseStates:    map[string]float64{StateProcessing: 0.2, StateActing: 0.7, StateIdle: 0.1},
			InternalStates: map[string]float64{StateActing: 0.9, StateIdle: 0.1},
		},
	}
)

// ActiveInferenceAgent models an agent with a current state and provides methods for state transitions, event perceptions, and actions based on Bayesian graphs.
type ActiveInferenceAgent struct {
	currentState string
}

// NewActiveInferenceAgent initializes a new agent with a specified initial state, ensuring it's valid.
func NewActiveInferenceAgent(initialState string) (*ActiveInferenceAgent, error) {
	if _, exists := agentGraphs[initialState]; !exists {
		return nil, fmt.Errorf("invalid initial state: %s", initialState)
	}
	return &ActiveInferenceAgent{currentState: initialState}, nil
}

// UpdateState transitions the agent to a new state based on the Bayesian graph.
func (a *ActiveInferenceAgent) UpdateState() error {
	graph, ok := agentGraphs[a.currentState]
	if !ok {
		return fmt.Errorf("state %s not found in Bayesian graph", a.currentState)
	}
	next, err := weightedChoice(graph.InternalStates)
	if err != nil {
		return fmt.Errorf("leaving state %s: %w", a.currentState, err)
	}
	a.currentState = next
	return nil
}

// PerceiveEvent generates a perception based on the Bayesian graph.
func (a *ActiveInferenceAgent) PerceiveEvent() (string, error) {
	graph, ok := agentGraphs[a.currentState]
	if !ok {
		return "", fmt.Errorf("state %s not found in Bayesian graph", a.currentState)
	}
	return weightedChoice(graph.ExternalStates)
}

// DecideAction determines the next action based on the Bayesian graph.
func (a *ActiveInferenceAgent) DecideAction() (string, error) {
	graph, ok := agentGraphs[a.currentState]
	if !ok {
		return "", fmt.Errorf("state %s not found in Bayesian graph", a.currentState)
	}
	return weightedChoice(graph.ActionStates)
}

// weightedChoice draws a key with probability proportional to its weight.
func weightedChoice(weights map[string]float64) (string, error) {
	var total float64
	for _, weight := range weights {
		total += weight
	}
	if total <= 0 {
		return "", fmt.Errorf("no positive weight in %v", weights)
	}
	choice := ""
	remaining := rand.Float64() * total
	for key, weight := range weights {
		if weight <= 0 {
			continue
		}
		choice = key
		remaining -= weight
		if remaining < 0 {
			break
		}
	}
	return choice, nil
}

// simulateAgentBehavior simulates an agent perceiving events, deciding actions, and updating its state in a loop.
func simulateAgentBehavior(behaviorChannel chan<- string) error {
	defer close(behaviorChannel)
	agent, err := NewActiveInferenceAgent(StateIdle)
	if err != nil {
		return err
	}
	for i := 0; i < 10; i++ {
		perception, err := agent.PerceiveEvent()
		if err != nil {
			return err
		}
		action, err := agent.DecideAction()
		if err != nil {
			return err
		}
		behaviorChannel <- fmt.Sprintf("Perception: %s, Action: %s", perception, action)
		if err := agent.UpdateState(); err != nil {
			return err
		}
	}
	return nil
}

func main() {
	behaviorChannel := make(chan string, 10)
	simulationError := make(chan error, 1)
	go func() { simulationError <- simulateAgentBehavior(behaviorChannel) }()

	for behavior := range behaviorChannel {
		fmt.Printf("Agent behavior: %s\n", behavior)
	}
	if err := <-simulationError; err != nil {
		log.Fatalf("Simulation failed: %v", err)
	}
}
