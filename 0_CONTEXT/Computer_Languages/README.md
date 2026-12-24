# Active Inference / Free Energy Principle Implementations

This directory contains implementations of the Active Inference / Free Energy Principle across multiple programming languages. Each implementation demonstrates core concepts of active inference including belief updating, policy selection, and free energy minimization.

## Overview

Active Inference is a framework for understanding perception, action, and learning in biological and artificial agents. It formalizes the idea that agents act to minimize surprise or prediction error by maintaining internal models of the world.

### Core Concepts Implemented

- **Generative Models**: Internal models of how observations are generated from hidden states
- **Belief Updating**: Bayesian inference to update beliefs about hidden states
- **Expected Free Energy**: Calculation of expected surprise under different policies
- **Policy Selection**: Choosing actions that minimize expected free energy
- **Perception-Action Loop**: Continuous cycle of sensing, inference, and action

## Language Implementations

All ports share one definition of variational and expected free energy, in
[FREE_ENERGY.md](FREE_ENERGY.md), and one reference model. In the status column:

- **✅ Checked**: on 23 December 2026 the port was run on Linux (x86-64), and its free
  energies, actions and beliefs matched `free_energy_reference.py` to four decimals.
- **⬜ Not checked**: written to the same definition, but no compiler was available, so it
  has not been run.
- **⬜ Does not run**: a sketch that no tool runs.
- **➖ Runs, differs**: it runs, but does not compute these free energies. Its README says
  what it computes instead.

`tests/test_free_energy_reference.py` repeats the check for the ports whose tools are
installed.

| Language | Status | Description | Needs |
|----------|--------|-------------|-------|
| **Brainfuck** | ➖ Runs, differs | Byte arithmetic on a tape; does not compute these free energies | Python 3 and several packages |
| **C** | ✅ Checked | An agent, and a teacher model | C compiler |
| **C++** | ✅ Checked | An agent and an ant colony | C++17 compiler, CMake |
| **C#** | ✅ Checked | An agent and an ant colony | .NET SDK 8+ |
| **COBOL** | ✅ Checked | Paragraphs over floating-point tables | GnuCOBOL |
| **Common Lisp** | ✅ Checked | A discrete agent | SBCL |
| **D** | ✅ Checked | A discrete agent | LDC |
| **Dart** | ✅ Checked | A discrete agent | Dart SDK 3+ |
| **Golang** | ✅ Checked | A discrete agent, and two concurrent simulations without free energy | Go |
| **Groovy** | ✅ Checked | A discrete agent | Groovy |
| **Haskell** | ✅ Checked | A discrete agent and an ant colony | GHC |
| **Java** | ✅ Checked | Ants that share an environment | Java 16+ |
| **JavaScript** | ✅ Checked | An agent and an ant colony | Node.js, mathjs |
| **Jock** | ⬜ Does not run | A sketch in another notation, and notes | None: nothing runs |
| **Julia** | ✅ Checked | An agent and a colony; separate RxInfer experiments not checked | Julia 1.7+ |
| **Kotlin** | ✅ Checked | An agent on the standard library | Java, kotlinc |
| **MATLAB/Octave** | ✅ Checked | An agent that learns its likelihood; checked with Octave | MATLAB or Octave |
| **Objective-C** | ✅ Checked | Foundation arrays; checked with GNUstep on Linux | Xcode CLT, or clang and GNUstep |
| **Perl** | ✅ Checked | A discrete agent, and a loop without free energy | Perl 5 |
| **PHP** | ✅ Checked | An agent that learns its likelihood | PHP 8.0+ |
| **PowerShell** | ✅ Checked | A discrete agent | PowerShell 7 |
| **Python** | ✅ Checked | Student-teacher decision process | NumPy, SciPy, Matplotlib |
| **R** | ✅ Checked | R6 classes for an agent and an ant colony | R, R6 |
| **Ruby** | ✅ Checked | An agent that learns its likelihood | Ruby 2.7+ |
| **Rust** | ✅ Checked | An agent on ndarray that learns its model | Cargo, ndarray |
| **Scala** | ✅ Checked | An agent on immutable collections | Scala or sbt |
| **Scheme** | ✅ Checked | A discrete agent | Chibi-Scheme or Guile 3 |
| **Shell** | ✅ Checked | Bash for the state and awk for the arithmetic | Bash 4.3+, awk |
| **Solidity** | ✅ Checked | A contract in fixed-point arithmetic, run on an in-memory EVM | Node.js 22+, npm |
| **SQL** | ✅ Checked | Views and a trigger that runs each cycle | SQLite 3.35+ with math functions |
| **Swift** | ⬜ Not checked | An agent on value types | Swift 5.9+ |
| **Tcl** | ✅ Checked | A discrete agent | Tcl 8.5+ |
| **TypeScript** | ✅ Checked | A typed agent and an ant colony | Node.js, TypeScript, mathjs |
| **Ada** | ✅ Checked | An agent as a protected object | GNAT |
| **Assembly** | ✅ Checked | x86-64, with x87 logarithms | NASM, C compiler, x86-64 Linux |
| **Clojure** | ✅ Checked | A discrete agent | Clojure or Leiningen |
| **Crystal** | ✅ Checked | A discrete agent | Crystal |
| **Elixir** | ✅ Checked | An agent as a GenServer | Elixir 1.14+ |
| **Erlang** | ✅ Checked | An agent as a process | Erlang/OTP |
| **F#** | ✅ Checked | A discrete agent | .NET SDK 8+ |
| **Fortran** | ✅ Checked | A discrete agent | gfortran |
| **Lua** | ✅ Checked | A discrete agent | Lua 5.3+ |
| **Nim** | ✅ Checked | A discrete agent | Nim |
| **OCaml** | ✅ Checked | A discrete agent | OCaml |
| **Odin** | ⬜ Not checked | A discrete agent | Odin |
| **Pascal** | ✅ Checked | A discrete agent | Free Pascal |
| **Prolog** | ✅ Checked | A discrete agent | SWI-Prolog |
| **Racket** | ✅ Checked | A discrete agent | Racket |
| **V** | ⬜ Not checked | A discrete agent | V |
| **Zig** | ✅ Checked | A discrete agent | Zig |

## Implementation Patterns

### Core Components

Each implementation typically includes:

1. **Agent Structure**: Defines the agent's internal state and parameters
2. **Generative Model**: A, B, C, D matrices or equivalent structures
3. **Inference Engine**: Belief updating and policy selection algorithms
4. **Environment Interface**: Interaction with external world
5. **Visualization/Analysis**: Results display and analysis tools

### Common Approaches

- **Student-Teacher Models**: Learning through interaction (Python, C)
- **Ant Colony Optimization**: Swarm intelligence (Java, Golang)
- **POMDP Frameworks**: Partially observable decision processes
- **Bayesian Networks**: Probabilistic graphical models
- **Category Theory**: Mathematical structure preservation (Jock, Haskell)

## Getting Started

### Prerequisites

Most implementations require only standard libraries. For advanced features:

```bash
# Python
pip install numpy scipy matplotlib

# Julia
using Pkg; Pkg.add("RxInfer")

# Rust
cargo add ndarray thiserror

# JavaScript/TypeScript
npm install @types/node
```

### Running Examples

Each language directory contains:

- Main implementation file(s)
- `run.sh` — automated execution script
- `README.md` — language-specific documentation

### CLI Usage

```bash
# Run all implementations sequentially
./run_all.sh

# Run a specific language
./run_all.sh python
./run_all.sh rust

# List all available languages
./run_all.sh --list

# Run in parallel
./run_all.sh --parallel

# Python master controller (richer features)
python3 master_controller.py status
python3 master_controller.py run python
python3 master_controller.py benchmark
python3 master_controller.py deps
```

See `run_all.sh --help` or `python3 master_controller.py --help` for full options.

## Architecture Patterns

### Modular Design

```
Language/
├── Core/           # Core active inference algorithms
├── Models/         # Specific model implementations
├── Environments/   # Environment interfaces
├── Utils/          # Helper functions and utilities
├── Examples/       # Usage examples
└── Tests/          # Test suites
```

### Common Interfaces

Most implementations follow similar interfaces:

```python
# Python example
class ActiveInferenceAgent:
    def __init__(self, config):
        # Initialize generative model
        pass

    def update_beliefs(self, observation):
        # Bayesian belief updating
        pass

    def select_action(self):
        # Policy selection via EFE minimization
        pass

    def step(self, observation):
        # Perception-action cycle
        pass
```

## Performance Characteristics

These ratings are rough expectations for each language, not measurements of the ports.

| Language | Performance | Memory Usage | Concurrency | Ecosystem |
|----------|-------------|--------------|-------------|-----------|
| **C** | ⭐⭐⭐⭐⭐ | ⭐⭐⭐⭐⭐ | ⭐⭐ | ⭐⭐ |
| **Rust** | ⭐⭐⭐⭐⭐ | ⭐⭐⭐⭐⭐ | ⭐⭐⭐⭐ | ⭐⭐⭐ |
| **Julia** | ⭐⭐⭐⭐⭐ | ⭐⭐⭐⭐ | ⭐⭐⭐⭐ | ⭐⭐⭐⭐ |
| **Golang** | ⭐⭐⭐⭐ | ⭐⭐⭐⭐ | ⭐⭐⭐⭐⭐ | ⭐⭐⭐⭐ |
| **Python** | ⭐⭐⭐ | ⭐⭐⭐ | ⭐⭐⭐ | ⭐⭐⭐⭐⭐ |
| **Java** | ⭐⭐⭐⭐ | ⭐⭐⭐ | ⭐⭐⭐⭐ | ⭐⭐⭐⭐⭐ |
| **Ada** | ⭐⭐⭐⭐ | ⭐⭐⭐⭐ | ⭐⭐⭐ | ⭐⭐⭐ |
| **Assembly** | ⭐⭐⭐⭐⭐ | ⭐⭐⭐⭐⭐ | ⭐ | ⭐ |
| **Clojure** | ⭐⭐⭐ | ⭐⭐⭐ | ⭐⭐⭐⭐ | ⭐⭐⭐⭐⭐ |
| **Crystal** | ⭐⭐⭐⭐ | ⭐⭐⭐⭐ | ⭐⭐⭐ | ⭐⭐⭐ |
| **Elixir** | ⭐⭐⭐⭐ | ⭐⭐⭐ | ⭐⭐⭐⭐⭐ | ⭐⭐⭐⭐ |
| **Erlang** | ⭐⭐⭐⭐ | ⭐⭐⭐ | ⭐⭐⭐⭐⭐ | ⭐⭐⭐⭐ |
| **F#** | ⭐⭐⭐⭐ | ⭐⭐⭐⭐ | ⭐⭐⭐⭐ | ⭐⭐⭐⭐⭐ |
| **Fortran** | ⭐⭐⭐⭐⭐ | ⭐⭐⭐⭐⭐ | ⭐⭐ | ⭐⭐⭐ |
| **Lua** | ⭐⭐⭐⭐ | ⭐⭐⭐⭐⭐ | ⭐⭐ | ⭐⭐⭐ |
| **Nim** | ⭐⭐⭐⭐ | ⭐⭐⭐⭐ | ⭐⭐⭐ | ⭐⭐⭐ |
| **OCaml** | ⭐⭐⭐⭐⭐ | ⭐⭐⭐⭐ | ⭐⭐⭐ | ⭐⭐⭐⭐ |
| **Pascal** | ⭐⭐⭐⭐ | ⭐⭐⭐⭐ | ⭐⭐ | ⭐⭐⭐ |
| **Prolog** | ⭐⭐⭐ | ⭐⭐⭐⭐ | ⭐⭐⭐ | ⭐⭐⭐ |
| **Racket** | ⭐⭐⭐⭐ | ⭐⭐⭐⭐ | ⭐⭐⭐ | ⭐⭐⭐⭐ |
| **Zig** | ⭐⭐⭐⭐⭐ | ⭐⭐⭐⭐⭐ | ⭐⭐⭐ | ⭐⭐⭐ |

## Contributing

### Adding New Languages

1. Create language directory: `LanguageName/`
2. Implement core active inference algorithms
3. Create `run.sh` (executable) and `README.md`
4. Add the language to `languages.json` (canonical registry)
5. Run `./run_all.sh <language>` to verify
6. Update this README's language table

### Implementation Guidelines

- Follow language-specific conventions
- Include comprehensive documentation
- Provide working examples
- Implement core active inference concepts
- Handle errors gracefully

### Testing

Each implementation should include:

- Unit tests for core functions
- Integration tests for agent behavior
- Performance benchmarks
- Documentation examples

## Research Applications

### Neuroscience

- Perception and sensory processing
- Decision-making under uncertainty
- Motor control and action selection
- Learning and memory formation

### Artificial Intelligence

- Autonomous agents and robots
- Reinforcement learning
- Cognitive architectures
- Multi-agent systems

### Complex Systems

- Swarm intelligence
- Collective behavior
- Self-organization
- Adaptive systems

## References

### Key Papers

1. **Friston, K. (2010)**: The free-energy principle: a unified brain theory?
2. **Friston, K. et al. (2017)**: Active inference and learning
3. **Da Costa, L. et al. (2020)**: Active inference on discrete state-spaces
4. **Parr, T. & Friston, K. (2019)**: Generalised free energy and active inference

### Books

- Friston, K. (2019): *A free energy principle for a particular physics*
- Buckley, C. et al. (2017): *The free energy principle*

## License

This collection of implementations is provided under the CC BY 4.0 License consistent with the parent Active InferAnts framework.

## Acknowledgments

Implementations inspired by:

- Karl Friston's work on Active Inference
- The PyMDP library (Python)
- Various research papers and tutorials
- Open-source active inference community

---

*For questions or contributions, please see individual language directories or create an issue in the main repository.*
