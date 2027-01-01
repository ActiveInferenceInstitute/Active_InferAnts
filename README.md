# 🧠 Active InferAnts

**A Multi-Language Active Inference Framework for Advanced AI Research and Applications**

[![License: CC BY 4.0](https://img.shields.io/badge/License-CC%20BY%204.0-lightgrey.svg)](https://creativecommons.org/licenses/by/4.0/)
[![Python 3.12+](https://img.shields.io/badge/python-3.12+-blue.svg)](https://www.python.org/downloads/)
[![Multi-Language](https://img.shields.io/badge/languages-50-green.svg)](#multi-language-support)
[![Active Inference](https://img.shields.io/badge/AI-Active_Inference-purple.svg)](https://en.wikipedia.org/wiki/Active_inference)

Welcome to **Active InferAnts** - a comprehensive, multi-language framework that implements Active Inference algorithms across 50 programming languages. This project serves as both a research platform for studying active inference mechanisms and a practical toolkit for building sophisticated AI applications that can learn, adapt, and make decisions in complex environments.

## Table of Contents

- [🧠 Active InferAnts](#-active-inferants)
  - [Table of Contents](#table-of-contents)
  - [🎯 Overview](#-overview)
  - [✨ Key Features](#-key-features)
  - [📚 Documentation](#-documentation)
  - [🚀 Quick Start](#-quick-start)
  - [📦 Installation](#-installation)
  - [🛠️ Usage](#️-usage)
  - [🏗️ Project Architecture](#️-project-architecture)
    - [Core Directory Structure](#core-directory-structure)
    - [Multi-Language Support](#multi-language-support)
  - [🔌 APIs](#-apis)
  - [🧪 Testing & Quality Assurance](#-testing--quality-assurance)
  - [📊 Performance & Benchmarking](#-performance--benchmarking)
  - [🔧 Development](#-development)
  - [🚨 Troubleshooting](#-troubleshooting)
  - [🤝 Contributing](#-contributing)
  - [📄 License](#-license)
  - [🙏 Acknowledgments](#-acknowledgments)
  - [📞 Contact](#-contact--community)

## 🎯 Overview

**Active InferAnts** represents a groundbreaking approach to implementing Active Inference algorithms - a mathematical framework for understanding perception, learning, and decision-making in biological and artificial agents. Our system uniquely combines:

- **Multi-Language Implementation**: Core Active Inference algorithms implemented in 50 registered programming languages
- **Ant Colony Optimization**: Nature-inspired optimization strategies integrated with Active Inference principles
- **Modular Architecture**: Clean separation of concerns across 6 operational phases
- **Research-to-Production Pipeline**: From theoretical models to deployable applications

### What is Active Inference?

Active Inference is a mathematical framework that explains how biological agents (including humans) perceive, learn, and act in uncertain environments. It proposes that agents minimize "surprise" by constantly updating their beliefs about the world and taking actions to confirm those beliefs.

### Why Active InferAnts?

Traditional AI approaches often separate perception, learning, and action. Active Inference unifies these processes under a common mathematical framework, enabling more robust, adaptable, and biologically-plausible AI systems.

### Key Innovation: Multi-Language Approach

By implementing the same algorithms in multiple programming languages, we ensure:
- **Algorithm Correctness**: Cross-validation across language implementations
- **Performance Benchmarking**: Direct comparison of language capabilities
- **Accessibility**: Choose the best language for your specific use case
- **Educational Value**: Learn Active Inference concepts across different programming paradigms

## ✨ Key Features

### 🤖 Core AI Capabilities
- **Advanced Active Inference**: State-of-the-art implementations of variational message passing and belief propagation
- **Ant Colony Optimization**: Nature-inspired algorithms for complex optimization problems
- **Multi-Agent Systems**: Distributed inference across multiple agents with pheromone-based communication
- **Adaptive Learning**: Real-time belief updating and policy optimization
- **Uncertainty Quantification**: Robust handling of environmental uncertainty and sensor noise

### 🏗️ Architecture & Design
- **Modular Pipeline**: 6-phase operational framework (Prepare → Operate → Measure → Report → Follow-up → API)
- **Multi-Language Support**: 50 programming languages with consistent APIs
- **Plugin Architecture**: Extensible design for custom algorithms and integrations
- **Configuration Management**: Flexible parameter system with JSON-based configuration
- **Security-First**: Built-in encryption, hashing, and secure communication utilities

### 🔧 Technical Features
- **High Performance**: Parallel processing and GPU acceleration support
- **Cross-Platform**: Runs on Linux, macOS, Windows, and cloud environments
- **Real-Time Processing**: Low-latency inference for time-critical applications
- **Scalable Architecture**: From edge devices to distributed cloud deployments
- **Memory Efficient**: Optimized data structures for large-scale problems

### 📊 Analysis & Visualization
- **Rich Visualizations**: Interactive plots for belief states, free energy landscapes, and agent behavior
- **Performance Monitoring**: Real-time metrics and comprehensive benchmarking tools
- **Debugging Support**: Detailed logging and state inspection capabilities
- **Report Generation**: Automated generation of analysis reports and performance summaries

### 🔌 Integration Ecosystem
- **REST APIs**: FastAPI-based knowledge management and inference services
- **Knowledge Storage**: SQLAlchemy primary store, SQLite by default, with optional best-effort MongoDB, Redis, Neo4j and Elasticsearch secondaries.
- **Third-Party Integrations**: BPMN, Coda, ActivityPub, Nostr, Kafka, and more
- **Container Ready**: Docker support for easy deployment and scaling

## 🧬 Model specification (GNN)

The framework's continuous Gaussian agent (`active_infer_ants/agent.py`) is specified in
[`gnn/gaussian_agent.gnn.md`](gnn/gaussian_agent.gnn.md) in
[Generalized Notation Notation](https://github.com/ActiveInferenceInstitute/Generalized_Notation_Notation)
(GNN): the identity dynamics and readout, the process and sensory covariances that carry the
`prior_precision` / `sensory_precision` parameters, the preferred-state prior, and the
`infer()` posterior update.

The specification is validated against the GNN revision pinned in
[`gnn/upstream.json`](gnn/upstream.json) (schema `gnn-importer-pin/v1`:
`ActiveInferenceInstitute/Generalized_Notation_Notation` at `v6.0.0`, commit
`fe5f9cc0d717e71e3855e0029843da4cc98ef3d4`), read from that pinned commit (via
`git archive`) rather than from the GNN checkout's working tree:

```bash
./run.sh gnn    # provisions the pinned parser, runs the shared reader, validates the spec
```

The arm provisions the pinned commit into a directory it creates under the
gitignored `.cache/gnn/<pin commit>` (or a fresh sibling if that path is
occupied and unusable). The released standalone bootstrap checks the package
against the published v6.0.0 source manifest before the shared reader validates
the pin, pointer and specification. It then runs
`scripts/validate_gnn_spec.py` and the `gnn`-marked tests in
`tests/test_gnn_conformance.py`. A `GNN_ROOT` you set yourself is read-only: the
arm verifies the pin, runtime and exact package source without fetching,
installing or deleting inside the checkout. The script parses the specification with the pinned
GNN extractor and checks the extracted matrices and parameters against the
framework agent, including that `infer()` performs exactly the declared Gaussian
posterior update; the tests assert the pin record through the shared reader, the
specification's required sections, the declared dimensions, and that a mutated
model is rejected. A mandatory Gaussian checkpoint compares one Python posterior
update with an independent Node.js test oracle; it does not compare maintained
language ports. The module is marked `gnn`, so `./run.sh test-fast` needs neither
Node.js nor a GNN checkout. When `GNN_ROOT` selects a checkout explicitly, an
unusable checkout fails rather than skips. When editing the specification,
start from GNN's [Start Here](https://github.com/ActiveInferenceInstitute/Generalized_Notation_Notation/blob/v6.0.0/docs/START_HERE.md),
[framework integration guide](https://github.com/ActiveInferenceInstitute/Generalized_Notation_Notation/blob/v6.0.0/docs/gnn/integration/framework_integration_guide.md),
and [syntax reference](https://github.com/ActiveInferenceInstitute/Generalized_Notation_Notation/blob/v6.0.0/docs/gnn/reference/gnn_syntax.md).
For the wider picture (the adoption patterns sibling repositories use, pin
discipline, and the drift guard these checks implement), see GNN's
[downstream adoption guide](https://github.com/ActiveInferenceInstitute/Generalized_Notation_Notation/blob/v6.0.0/docs/gnn/integration/downstream_adoption.md).

### Local PR validation

Use Python 3.12 and uv to validate the exact PR head in a clean checkout.
For the full gate, install a supported [Node.js LTS release](https://nodejs.org/en/download)
(22, 24, or 26) and make sure `node` is on `PATH`. The GNN arm checks Node.js
before preparing the parser; the test oracle needs no npm dependencies.
`./run.sh setup` installs only the locked Python environment, and `setup`,
`lint`, `docs`, and `test-fast` do not require Node.js.

Confirm that the checkout matches the open PR before running the gate.

```sh
set -eu
repo=ActiveInferenceInstitute/Active_InferAnts
: "${PR_NUMBER:?Set PR_NUMBER}"
pr_head=$(gh pr view "$PR_NUMBER" --repo "$repo" --json headRefOid --jq .headRefOid </dev/null)
test "$(git rev-parse HEAD </dev/null)" = "$pr_head"
test -z "$(git status --porcelain=v1 --untracked-files=all </dev/null)"
```

```sh
node --version  # expect v22.x, v24.x, or v26.x
UV_PYTHON=3.12 ./run.sh setup lint docs test-fast gnn
```

The `gnn` arm provisions the parser revision in [`gnn/upstream.json`](gnn/upstream.json).
For an offline run, prepare the locked Python and parser environments first,
then set `UV_OFFLINE=true`, `GNN_ROOT`, and `GNN_PYTHON`. The parser checkout
is read-only and must match the pin. Its interpreter needs `numpy`,
`defusedxml`, and `PyYAML`.

**Hosted CI is currently unavailable.** GitHub Actions is unavailable for the
organization, so `.github/workflows/ci.yml` does not run. Until hosted runs
return, the local gate above on the exact PR head is the merge evidence. The
workflow is prepared as an advisory (non-required) lane: pull requests opt in
with the `ci:hosted` label for one Python 3.12 `test` leg plus path-scoped
`gnn conformance (pinned)`, while push to `main`, `workflow_dispatch` and the
weekly schedule run the full 3.12-3.14 matrix and GNN conformance.

Record the tested commit and passing gate results on the PR. Verify that the
GNN suite ran with zero skips, failures, or errors. Rerun the gate if the PR
head changes and satisfy any required checks shown by GitHub before merging.

### 🔗 Related repositories

- [Generalized_Notation_Notation](https://github.com/ActiveInferenceInstitute/Generalized_Notation_Notation) —
  the specification and implementation core this repository's agent spec is pinned to.
- [ants](https://github.com/ActiveInferenceInstitute/ants) — the 2021 ant-colony foraging
  model this framework grew out of; it owns that model's GNN specification.
- [Active_Skillference](https://github.com/ActiveInferenceInstitute/Active_Skillference) —
  the micro-learning platform whose discrete agent kernel is specified in its own `gnn/`
  directory.

Each model has one canonical home: this repository specifies its framework agent, while the
ant-colony MDP and the discrete curriculum agent live with the repositories that implement
them.

## 📚 Documentation

The modular documentation hub lives in [`docs/`](docs/README.md) and is published with
MkDocs ([`mkdocs.yml`](mkdocs.yml)). Every document is indexed from
[`docs/documentation-index.md`](docs/documentation-index.md); the rendered entry point is
[`docs/index.md`](docs/index.md).

| Start here | Document |
|------------|----------|
| New to Active Inference | [Active Inference Primer](docs/concepts/active_inference_primer.md) |
| Run the code | [Getting Started](docs/guides/getting_started.md) |
| Build an agent | [Your First Agent](docs/tutorials/first_agent.md) |
| Understand the pipeline | [Pipeline Overview](docs/architecture/pipeline_overview.md) |
| Use the APIs | [Knowledge API](docs/api/knowledge_api.md) · [MetaInformAnt API](docs/api/metainformant_api.md) |
| Test and verify | [Testing Strategy](docs/testing/testing_strategy.md) |
| Run the checks | [Run Guide](docs/RUN_GUIDE.md) (arms, lint surface, CI mapping) |
| Read the manuscript | [Software methods and rendering](docs/manuscript/README.md) |
| Find a document | [Documentation Index](docs/documentation-index.md) · [Gate metrics](docs/_generated/gate_metrics.md) |

Build the site locally with `./run.sh docs` (or `mkdocs serve` for a live preview;
both come from the `docs` extra installed by `./run.sh setup`).

## 🚀 Quick Start

Get up and running with Active InferAnts in under 5 minutes:

### Option 1: Run All Language Implementations
```bash
# Clone the repository
git clone https://github.com/ActiveInferenceInstitute/Active_InferAnts.git
cd Active_InferAnts

# Prepare directories and check requirements; install any missing toolchains before running
python3 0_CONTEXT/Computer_Languages/master_controller.py setup
python3 0_CONTEXT/Computer_Languages/master_controller.py run
```

### Option 2: Run Python Implementation Only

Follow [Core Installation](#core-installation) before running this example.

```python
# Basic Active Inference example
from active_infer_ants import InferenceModel

# Initialize with default configuration
model = InferenceModel()

# Run inference for 1000 iterations
results = model.run(max_iterations=1000)

# Visualize results
model.visualize(results)
```

### Option 3: Start the Knowledge API
```bash
# Start the FastAPI knowledge management service
cd 6_API && python3 Knowledge_API.py

# API will be available at http://localhost:8000
# Interactive docs at http://localhost:8000/api/docs
```

### Option 4: Run Benchmarks
```bash
# Run comprehensive performance benchmarks
python3 0_CONTEXT/Computer_Languages/master_controller.py benchmark

# View status dashboard
python3 0_CONTEXT/Computer_Languages/master_controller.py status
```

## 📦 Installation

### Prerequisites

- **Python 3.12+** (for core functionality and master controller)
- **Git** (for cloning and version control)
- **50 Programming Languages** (optional, for multi-language implementations)

### Core Installation

```bash
# Clone the repository
git clone https://github.com/ActiveInferenceInstitute/Active_InferAnts.git
cd Active_InferAnts

# Create an environment and install the package and its CLI
python3 -m venv .venv
. .venv/bin/activate
python -m pip install -e .
```

### Multi-Language Setup

Check the required compilers and interpreters before running the multi-language
implementations:

```bash
# Prepare directories and check dependencies
python3 0_CONTEXT/Computer_Languages/master_controller.py setup

# Report toolchain availability for all languages
python3 0_CONTEXT/Computer_Languages/config_manager.py --all
```

Install any missing toolchains needed by the languages you plan to run.

### Docker Installation

```bash
# Build the Docker image
docker build -t active-inferants .

# Run the container (the API requires a key on its public bind)
docker run -p 8000:8000 -e KNOWLEDGE_API_KEY=change-me active-inferants

# Local development only: explicitly allow the unauthenticated open mode
# docker run -p 8000:8000 -e KNOWLEDGE_ALLOW_INSECURE=1 active-inferants
```

### Development Installation

```bash
# One environment spec, and the gate that uses it
./run.sh setup

# Install the pre-commit hook (it calls ./run.sh lint)
pre-commit install

# Set up all language environments
python3 0_CONTEXT/Computer_Languages/master_controller.py setup
```

### System Requirements

- **Minimum**: 4GB RAM, 2GB disk space
- **Recommended**: 16GB RAM, 10GB disk space for full multi-language setup
- **GPU**: Optional, CUDA-compatible GPU for accelerated computations

### Dependencies Overview

- **Core**: NumPy, SciPy, Matplotlib, pandas, seaborn
- **APIs**: FastAPI, uvicorn, SQLAlchemy, Pydantic
- **Databases**: SQLite (default) with optional PostgreSQL, MongoDB, Redis, Neo4j, Elasticsearch backends
- **Visualization**: Matplotlib, Plotly, Seaborn
- **Security**: cryptography, argon2-cffi

## 🛠️ Usage

### Basic Active Inference

```python
from active_infer_ants import ActiveInferenceAgent, Environment

# Create an environment
env = Environment(config={"complexity": 3, "uncertainty": 0.2})

# Initialize an Active Inference agent
agent = ActiveInferenceAgent(
    sensory_precision=5,
    prior_precision=2,
    learning_rate=0.1
)

# Run inference loop
for iteration in range(1000):
    # Sense the environment
    observation = env.observe()

    # Update beliefs and plan actions
    action = agent.infer(observation)

    # Execute action and get reward
    reward = env.step(action)

    # Learn from the experience
    agent.learn(reward)

# Visualize final beliefs
agent.visualize_beliefs()
```

### Multi-Agent Simulation

```python
from active_infer_ants import AntColony, PheromoneNetwork

# Create a colony of 50 agents
colony = AntColony(n_agents=50)

# Initialize pheromone communication network
pheromones = PheromoneNetwork(colony.agents)

# Run distributed optimization
for iteration in range(100):
    # Each agent performs active inference
    actions = colony.parallel_inference()

    # Update pheromone trails
    pheromones.update_trails(actions)

    # Agents learn from collective experience
    colony.learn_from_colony(pheromones.get_pheromone_map())

# Analyze emergent behavior
colony.analyze_emergent_behavior()
```

### Using the Master Controller

```bash
# Run all language implementations
python3 0_CONTEXT/Computer_Languages/master_controller.py run

# Run specific language implementation
python3 0_CONTEXT/Computer_Languages/master_controller.py run python

# Run comprehensive benchmarks
python3 0_CONTEXT/Computer_Languages/master_controller.py benchmark

# Generate detailed reports
python3 0_CONTEXT/Computer_Languages/master_controller.py report

# View interactive status dashboard
python3 0_CONTEXT/Computer_Languages/master_controller.py status
```

### API Usage

```python
import requests

# Store knowledge
response = requests.post(
    "http://localhost:8000/api/knowledge/",
    json={
        "source": "experiment_001",
        "content": {"accuracy": 0.95, "parameters": {"lr": 0.01}}
    },
    headers={"X-API-Key": "your-secret-key"}
)

# Retrieve knowledge
knowledge = requests.get(
    "http://localhost:8000/api/knowledge/experiment_001",
    headers={"X-API-Key": "your-secret-key"}
).json()
```

### Configuration

```python
# Using JSON configuration
config = {
    "max_iterations": 1000,
    "learning_rate": 0.1,
    "exploration_factor": 0.3,
    "visualization_enabled": True,
    "output_directory": "./results"
}

# Load from file
with open('config.json', 'r') as f:
    config = json.load(f)

# Initialize with custom config
agent = ActiveInferenceAgent.from_config(config)
```

### Advanced Examples

For comprehensive examples, see:
- [`1_PREPARE/Things/pymdp_Ant_1.py`](1_PREPARE/Things/pymdp_Ant_1.py) - Basic PyMDP implementation
- [`0_CONTEXT/Computer_Languages/Python/`](0_CONTEXT/Computer_Languages/Python/) - Python implementation details
- [`6_API/Knowledge_API.py`](6_API/Knowledge_API.py) - Full API implementation
- [`0_CONTEXT/Computer_Languages/test_suite.py`](0_CONTEXT/Computer_Languages/test_suite.py) - Testing framework

### Large files (GitHub release)

Three generated files over 5 MiB are kept in the GitHub release
[`large-files-v1`](https://github.com/ActiveInferenceInstitute/Active_InferAnts/releases/tag/large-files-v1)
rather than in git: the IC2S2 simulation log `0_CONTEXT/Systems/IC2S2/log.txt` and two
PreProGrant meta-analysis figures. `release-manifest.tsv` lists each asset with its size,
SHA-256 and original path. `scripts/fetch_release_assets.sh` downloads them back to those
paths (gitignored) and verifies every checksum.

## 🏗️ Project Architecture

### Core Operational Pipeline

Active InferAnts follows a 6-phase operational pipeline that transforms theoretical Active Inference models into deployable applications:

```mermaid
graph LR
    A[0_CONTEXT] --> B[1_PREPARE]
    B --> C[2_OPERATE]
    C --> D[3_MEASURE]
    D --> E[4_REPORT]
    E --> F[5_FOLLOWUP]
    F --> G[6_API]
```

#### Core Directory Structure

- **`0_CONTEXT/`** - Research context, specifications, and multi-language implementations
  - [`Computer_Languages/`](0_CONTEXT/Computer_Languages/) - 50 language implementations
  - [`specs_and_prompts/`](0_CONTEXT/specs_and_prompts/) - System specifications and prompts
  - [`Systems/`](0_CONTEXT/Systems/) - Specialized Active Inference systems
  - [`README.md`](0_CONTEXT/Computer_Languages/README.md) - Language implementation guide

- **`1_PREPARE/`** - Data preparation, configuration, and foundational components
  - [`configs/`](1_PREPARE/configs/) - Configuration management system
  - [`General/`](1_PREPARE/General/) - Core Active Inference algorithms
  - [`Methods/`](1_PREPARE/Methods/) - Research methods and theory translation
  - [`Things/`](1_PREPARE/Things/) - Agent implementations and digital twins
  - [`Utils/`](1_PREPARE/Utils/) - Security, compression, and utility modules

- **`2_OPERATE/`** - Runtime execution and simulation management
  - [`cognitive_utilities.py`](2_OPERATE/cognitive_utilities.py) - Core cognitive functions
  - [`execute_Simulation.py`](2_OPERATE/execute_Simulation.py) - Simulation orchestration
  - [`plan_Simulation.py`](2_OPERATE/plan_Simulation.py) - Simulation planning
  - [`render_Simulation.py`](2_OPERATE/render_Simulation.py) - Visualization and rendering

- **`3_MEASURE/`** - Analysis, statistics, and performance measurement
  - [`categorization.py`](3_MEASURE/categorization.py) - Result categorization
  - [`poly_functor.py`](3_MEASURE/poly_functor.py) - Advanced mathematical analysis
  - [`statistics.py`](3_MEASURE/statistics.py) - Statistical analysis tools
  - [`summarize.py`](3_MEASURE/summarize.py) - Automated summarization

- **`4_REPORT/`** - Reporting and communication systems
  - [`execute_report.py`](4_REPORT/execute_report.py) - Provider-dependent asynchronous reporting orchestration; real providers are not bundled.
  - [`specify_report.py`](4_REPORT/specify_report.py) - Report specifications

- **`5_FOLLOWUP/`** - Continuous improvement and follow-up actions
  - [`execute_followup.py`](5_FOLLOWUP/execute_followup.py) - Provider-dependent follow-up orchestration; real services are not bundled.
  - [`specify_followup.py`](5_FOLLOWUP/specify_followup.py) - Follow-up planning

- **`6_API/`** - REST APIs and external interfaces
  - [`Knowledge_API.py`](6_API/Knowledge_API.py) - Synchronous SQL-first knowledge API with best-effort secondary stores.
  - [`MetaInformAnt_API.py`](6_API/MetaInformAnt_API.py) - Meta-information API

- **`9_OTHER/`** - Third-party integrations and specialized modules
  - [`ActivityPub/`](9_OTHER/ActivityPub/) - ActivityPub protocol integration
  - [`BPMN/`](9_OTHER/BPMN/) - Business Process Model integration
  - [`Coda/`](9_OTHER/Coda/) - Coda platform integration
  - [`FOIA/`](9_OTHER/FOIA/) - Freedom of Information Act data processing
  - [`Github/`](9_OTHER/Github/) - GitHub integration utilities
  - [`HoloChain/`](9_OTHER/HoloChain/) - Holochain distributed ledger integration
  - [`Kafka/`](9_OTHER/Kafka/) - Apache Kafka integration
  - [`Nostr/`](9_OTHER/Nostr/) - Nostr protocol integration
  - [`TheBrain/`](9_OTHER/TheBrain/) - TheBrain mind mapping integration

#### Multi-Language Support

Active InferAnts implements Active Inference algorithms in 50 programming languages, ensuring:

- **Algorithm Validation**: Cross-language verification of mathematical correctness
- **Performance Benchmarking**: Direct comparison across language implementations
- **Accessibility**: Choose the optimal language for your specific requirements
- **Educational Value**: Learn Active Inference across different programming paradigms

**Supported Languages:**
- **Systems Languages**: Rust, C++, C, Zig, Go, Nim, Odin
- **Scientific Computing**: Python, R, Julia, MATLAB
- **Functional Languages**: Haskell, OCaml, F#, Elixir, Erlang, Clojure
- **Scripting Languages**: JavaScript, TypeScript, Ruby, Perl, PHP, Lua
- **Enterprise Languages**: Java, C#, Scala, Kotlin
- **Specialized**: Assembly, Brainfuck, Jock, V, Prolog, Fortran, Pascal, SQL

**Key Files:**
- [`master_controller.py`](0_CONTEXT/Computer_Languages/master_controller.py) - Central orchestration
- [`run_all.sh`](0_CONTEXT/Computer_Languages/run_all.sh) - Multi-language runner
- [`test_suite.py`](0_CONTEXT/Computer_Languages/test_suite.py) - Comprehensive testing framework
- [`config_manager.py`](0_CONTEXT/Computer_Languages/config_manager.py) - Dependency management

## 🔌 APIs

### Knowledge Management API

A FastAPI knowledge service with synchronous SQLAlchemy access. SQLite is the
default primary; configured synchronous clients provide optional best-effort
MongoDB, Redis, Neo4j and Elasticsearch operations.

SQL is authoritative. Reads/lists query SQL, not Redis; Redis is a secondary
copy, not a read-through cache. SQL and secondary operations are not one atomic
transaction. Secondary failures can leave missing or stale copies; successful
primary writes do not guarantee real-time consistency or convergence.

Features: SQL-first CRUD and pagination; optional secondary stores;
environment-enabled API-key authentication on every knowledge CRUD/list route;
OpenAPI/Swagger and ReDoc. No search/analytics endpoints or distributed
transaction are exposed.

**Endpoints:**
- `POST /api/knowledge/` - Create knowledge entry
- `GET /api/knowledge/{source}` - Retrieve knowledge
- `PUT /api/knowledge/{source}` - Update knowledge
- `DELETE /api/knowledge/{source}` - Delete knowledge
- `GET /api/knowledge/` - List entries using `skip`/`limit` pagination.

### Meta-Information API

Advanced API for managing meta-information about Active Inference processes and agents:

**Key Features:**
- **Process Tracking**: Monitor inference processes in real-time
- **Agent Management**: Control and monitor multiple agents
- **Performance Metrics**: Real-time performance monitoring
- **Configuration Management**: Dynamic parameter adjustment
- **Health Checks**: System health and status monitoring

## 🧪 Testing & Quality Assurance

### Comprehensive Test Suite

Active InferAnts includes a sophisticated testing framework that ensures reliability across all implementations:

**Key Components:**
- **Multi-Language Testing**: Automated testing across 50 programming languages
- **Performance Benchmarking**: Cross-language performance comparisons
- **Algorithm Validation**: Mathematical correctness verification
- **Integration Testing**: End-to-end system validation
- **Continuous Integration**: Automated testing pipelines

**Test Categories:**
- **Unit Tests**: Individual algorithm and function testing
- **Integration Tests**: Component interaction validation
- **Performance Tests**: Benchmarking and profiling
- **Cross-Language Tests**: Consistency validation across implementations
- **Regression Tests**: Preventing functionality degradation

### Running Tests

The repository's single check entry point is `./run.sh`; each arm is the exact
command the `ci` workflow is written to run (see [`docs/RUN_GUIDE.md`](docs/RUN_GUIDE.md)). Before running
`gnn`, `test-full`, `gate`, or `metrics`, install Node.js as described in
[Local PR validation](#local-pr-validation):

```bash
./run.sh setup        # one locked environment: uv sync --locked --extra dev --extra docs
./run.sh lint         # ruff (maintained surface) + compile sweep of every tracked source
./run.sh test-fast    # pytest -m "not gnn"
./run.sh test-full    # pytest (adds the gnn-marked conformance module)
./run.sh docs         # mkdocs --strict, relative links, generated docs current
./run.sh gnn          # pinned GNN parser + specification conformance
./run.sh gate         # lint, test-fast, docs, gnn — everything, nothing twice
```

The multi-language implementation suites remain separate, and are unchanged by
the gate:

```bash
# Run all language implementations with testing
python3 0_CONTEXT/Computer_Languages/master_controller.py test

# Run specific language tests
python3 0_CONTEXT/Computer_Languages/master_controller.py test python

# Run comprehensive benchmark suite
python3 0_CONTEXT/Computer_Languages/test_suite.py
```

### Quality Metrics

- **Code Coverage**: unit tests cover the core `active_infer_ants` package, both REST APIs, and the correctness/security fixes (see `tests/`); no coverage percentage is claimed. Run `./run.sh test-full`.
- **Correctness**: every tracked Python source is compile-checked by `./run.sh lint` (no syntax errors)
- **Linting**: `./run.sh lint` is green on the maintained surface; the multi-language corpus is outside it (counts in [`docs/_generated/gate_metrics.md`](docs/_generated/gate_metrics.md))
- **Documentation**: `./run.sh docs` builds the MkDocs hub strictly and checks relative links; FastAPI generates the API OpenAPI/Swagger
- **Security**: security fixes are covered by the test suite (see `tests/`)
- **Measured numbers**: per-arm wall times and test counts live in [`docs/_generated/gate_metrics.md`](docs/_generated/gate_metrics.md), generated by `scripts/docgen/gate_metrics.py`

## 📊 Performance & Benchmarking

### Benchmarking Framework

Comprehensive performance analysis across all language implementations:

```bash
# The benchmark and report commands also need psutil
python3 -m pip install psutil

# Run performance benchmarks
python3 0_CONTEXT/Computer_Languages/master_controller.py benchmark

# Generate performance reports
python3 0_CONTEXT/Computer_Languages/master_controller.py report

# View interactive performance dashboard
bash 0_CONTEXT/Computer_Languages/status_dashboard.sh
```

### Performance Metrics

- **Execution Time**: Comparative analysis across languages
- **Memory Usage**: Peak and average memory consumption
- **Scalability**: Performance scaling with problem size
- **Accuracy**: Algorithm correctness and convergence rates
- **Resource Efficiency**: CPU and GPU utilization patterns

### Optimization Features

- **Parallel Processing**: Multi-core and distributed execution
- **GPU Acceleration**: CUDA and OpenCL support where applicable
- **Memory Optimization**: Efficient data structures and caching
- **Algorithm Tuning**: Automatic parameter optimization
- **Resource Monitoring**: Real-time performance tracking

## 🔧 Development

### Development Workflow

```bash
# Set up the development environment from uv.lock (uv 0.13.6)
./run.sh setup

# Run the gate: lint, fast tests, docs, GNN conformance
./run.sh gate

# Individual arms
./run.sh lint
./run.sh test-fast
./run.sh docs

# Re-measure the arms and rewrite docs/_generated/gate_metrics.md
./run.sh metrics

# Run development server
python3 6_API/Knowledge_API.py
```

### Code Quality Tools

- **Linting**: Ruff (lint + format), pinned in the `dev` extra and run by `./run.sh lint`; the pre-commit hook calls the same arm
- **Type Checking**: none configured — annotations are documentation, not a gate
- **Testing**: pytest, selected by the `gnn` marker so `./run.sh test-fast` needs no GNN checkout
- **Documentation**: MkDocs for the `docs/` hub, built strictly by `./run.sh docs`; FastAPI-generated OpenAPI for the APIs
- **CI/CD**: `.github/workflows/ci.yml` is written to run the same arms as an advisory lane (full Python 3.12–3.14 matrix on push to `main`, `workflow_dispatch` and the weekly schedule; one 3.12 leg plus path-scoped GNN conformance for `ci:hosted`-labeled PRs); while hosted Actions is unavailable, the local gate is the evidence

### Contributing Guidelines

1. **Fork and Clone**: Fork the repository and create a feature branch
2. **Code Standards**: Follow PEP 8 and project-specific guidelines
3. **Testing**: Add comprehensive tests for new features
4. **Documentation**: Update documentation for any new functionality
5. **Cross-Language Consistency**: Ensure implementations work across all supported languages
6. **Performance**: Include performance benchmarks for significant changes

### Development Commands

```bash
# Clean all outputs and caches
python3 0_CONTEXT/Computer_Languages/master_controller.py clean

# Check dependencies
python3 0_CONTEXT/Computer_Languages/config_manager.py --all

# Install a language's dependencies
python3 0_CONTEXT/Computer_Languages/config_manager.py --install <language>

# Generate comprehensive reports
python3 0_CONTEXT/Computer_Languages/master_controller.py report
```

## 🚨 Troubleshooting

### Common Issues and Solutions

#### Installation Issues

**Problem**: Missing dependencies after installation
```bash
# Solution: Run dependency check and installation
python3 0_CONTEXT/Computer_Languages/config_manager.py --all
python3 0_CONTEXT/Computer_Languages/master_controller.py setup
```

**Problem**: Permission denied when running scripts
```bash
# Solution: Make scripts executable
chmod +x 0_CONTEXT/Computer_Languages/run_all.sh
chmod +x 0_CONTEXT/Computer_Languages/status_dashboard.sh
```

#### Runtime Issues

**Problem**: API server fails to start
```bash
# Check database connections
python3 -c "import redis; print('Redis OK')"  # Test Redis
python3 -c "import pymongo; print('MongoDB OK')"  # Test MongoDB

# Check configuration
cat config.json
```

**Problem**: Memory errors during large simulations
```bash
# Reduce simulation parameters
{
    "max_iterations": 500,  # Reduce from 1000
    "memory_limit": "4GB",
    "parallel_processes": 2  # Reduce parallelism
}
```

#### Multi-Language Issues

**Problem**: Specific language implementation fails
```bash
# Run individual language test
python3 0_CONTEXT/Computer_Languages/master_controller.py run <language>

# Check language-specific dependencies
python3 0_CONTEXT/Computer_Languages/config_manager.py --install <language>
```

**Problem**: Performance inconsistency across languages
```bash
# Run benchmark comparison
python3 0_CONTEXT/Computer_Languages/master_controller.py benchmark

# Check system resources
bash 0_CONTEXT/Computer_Languages/status_dashboard.sh
```

### Debug Mode

Enable detailed logging for troubleshooting:

```bash
# Set debug logging
export LOG_LEVEL=DEBUG
python3 0_CONTEXT/Computer_Languages/master_controller.py run

# View detailed logs
tail -f 0_CONTEXT/Computer_Languages/test_results/test_suite.log
```

### Getting Help

1. **Check Existing Issues**: Search [GitHub Issues](https://github.com/ActiveInferenceInstitute/Active_InferAnts/issues)
2. **Run Diagnostics**: Use the built-in status dashboard
3. **Review Documentation**: Start with the [documentation hub](docs/README.md)
4. **Community Support**: Join our [Discord community](https://discord.activeinference.institute)

## 🤝 Contributing

We welcome contributions from researchers, developers, and enthusiasts! Here's how to get involved:

### Ways to Contribute

- **🐛 Bug Reports**: Found a bug? [Open an issue](https://github.com/ActiveInferenceInstitute/Active_InferAnts/issues/new?template=bug_report.md)
- **💡 Feature Requests**: Have an idea? [Submit a feature request](https://github.com/ActiveInferenceInstitute/Active_InferAnts/issues/new?template=feature_request.md)
- **🔧 Code Contributions**: Ready to code? See our development workflow below
- **📚 Documentation**: Help improve documentation and tutorials
- **🧪 Testing**: Add test cases or improve test coverage
- **🌐 Language Ports**: Implement Active Inference in a new programming language

### Development Workflow

1. **Fork and Clone**
   ```bash
   git clone https://github.com/your-username/Active_InferAnts.git
   cd Active_InferAnts
   git checkout -b feature/your-amazing-feature
   ```

2. **Set Up Development Environment**
   ```bash
   python3 0_CONTEXT/Computer_Languages/master_controller.py setup
   ./run.sh setup
   pre-commit install
   ```

3. **Make Your Changes**
   - Follow our [coding standards](docs/guides/contributing.md)
   - Add comprehensive tests
   - Update documentation
   - Ensure cross-language consistency

4. **Test Your Changes**
   ```bash
   # Run the gate: lint, test-fast, docs, GNN conformance
   ./run.sh gate

   # Multi-language suites and benchmarks
   python3 0_CONTEXT/Computer_Languages/master_controller.py test
   python3 0_CONTEXT/Computer_Languages/master_controller.py benchmark
   ```

5. **Submit Your Contribution**
   ```bash
   git add .
   git commit -m "feat: add amazing new feature"
   git push origin feature/your-amazing-feature
   ```
   Then create a [pull request](https://github.com/ActiveInferenceInstitute/Active_InferAnts/pulls)

### Contribution Guidelines

- **Code Standards**: Follow PEP 8 for Python, and equivalent standards for other languages
- **Testing**: Maintain >90% test coverage for new code
- **Documentation**: Update relevant documentation for any new functionality
- **Performance**: Include benchmarks for performance-critical changes
- **Cross-Language**: Ensure new features work across supported languages
- **Security**: Follow security best practices and run security checks

### Recognition

Contributors are recognized through:
- Author credits in release notes
- Contributor spotlight in our newsletter
- Exclusive contributor swag
- Speaking opportunities at conferences

### Communication

- **Discussions**: Join [GitHub Discussions](https://github.com/ActiveInferenceInstitute/Active_InferAnts/discussions) for questions
- **Discord**: Real-time chat in our [Discord community](https://discord.activeinference.institute)
- **Newsletter**: Subscribe for updates and research highlights

## 📄 License

**Active InferAnts** is licensed under the [Creative Commons Attribution 4.0 International (CC BY 4.0)](LICENSE) license, the Active Inference Institute's standard license for open materials. This license allows you to:

- ✅ **Share**: Copy and redistribute the material in any medium or format
- ✅ **Adapt**: Remix, transform, and build upon the material for any purpose, including commercial use

### Conditions

- ⚠️ **Attribution**: You must give appropriate credit, provide a link to the license, and indicate if changes were made
- ❌ **No Additional Restrictions**: You may not apply legal terms or technological measures that legally restrict others from doing anything the license permits

### Attribution Requirements

When using or sharing this work, you must:

1. **Credit**: Provide attribution to "Active InferAnts" and link to the original repository
2. **License Notice**: Include the license text or a link to the license
3. **Indicate Changes**: Clearly indicate if you made any changes to the material
4. **Link**: Include a URI or hyperlink to the material to the extent reasonably practicable

### Example Attribution

```
"Active InferAnts" by Active Inference Institute (@docxology unless otherwise specified) is licensed under CC BY 4.0
```

### Third-Party Licenses

This project includes components with the following licenses:
- **Python Dependencies**: Various open-source licenses (see `requirements.txt`)
- **Multi-Language Runtimes**: Respective language runtime licenses
- **Database Components**: PostgreSQL (PostgreSQL License), MongoDB (SSPL), etc.

**Important Note**: The CC BY 4.0 license applies to the Active InferAnts framework and documentation. Third-party components may have different licenses that allow more permissive use. Always check individual component licenses for redistribution rights.

For detailed license information, see [LICENSE](LICENSE) and the [contribution guide](docs/guides/contributing.md) for third-party component notes.

## 🙏 Acknowledgments

### Research Foundations

Active InferAnts builds upon groundbreaking research in Active Inference and swarm intelligence:

- **Active Inference Theory**: Karl Friston, Rafal Bogacz, and the broader Active Inference research community
- **Ant Colony Optimization**: Marco Dorigo, Thomas Stützle, and swarm intelligence researchers
- **Free Energy Principle**: Foundational work on predictive coding and active inference
- **Multi-Language Research**: Cross-language algorithm validation and performance analysis

### Technical Contributors

Special thanks to our core development team and contributors who have made this project possible through their expertise in:

- **Machine Learning & AI**: Advanced algorithm implementation and optimization
- **Multi-Language Development**: Cross-platform implementation and maintenance
- **Systems Architecture**: Scalable system design and performance engineering
- **Research Software Engineering**: Best practices in scientific software development

### Community & Support

We gratefully acknowledge:

- **Beta Testers**: Early adopters who provided valuable feedback
- **Code Contributors**: Developers who contributed implementations and improvements
- **Research Collaborators**: Academic partners who validated our approaches
- **Open Source Community**: The broader community enabling this work

### Funding & Support

This project has been supported by:
- **Active Inference Institute**: Research funding and infrastructure
- **Open Source Grants**: Community contributions and sponsorships
- **Academic Partnerships**: Collaborative research initiatives

## 📞 Contact & Community

### Get In Touch

- **📧 Email**: [blanket@activeinference.institute](mailto:blanket@activeinference.institute)
- **🐛 Issues**: [GitHub Issues](https://github.com/ActiveInferenceInstitute/Active_InferAnts/issues)
- **💬 Discussions**: [GitHub Discussions](https://github.com/ActiveInferenceInstitute/Active_InferAnts/discussions)
- **💻 Discord**: [Active Inference Community](https://discord.activeinference.institute)
- **📱 Twitter**: [@ActiveInferAnts](https://twitter.com/ActiveInferAnts)
- **🔬 Research**: [Active Inference Institute](https://activeinference.institute)

### Support Channels

| Channel | Purpose |
|---------|---------|
| 🐛 GitHub Issues | Bug reports & technical issues |
| 💬 GitHub Discussions | Questions & community support |
| 💻 Discord | Real-time chat & community |
| 📧 Email | Business & partnership inquiries |

### Community Guidelines

- **Be Respectful**: Maintain a welcoming environment for all participants
- **Stay On Topic**: Keep discussions relevant to Active Inference and related topics
- **Share Knowledge**: Help others learn and contribute to the community
- **Follow the Contribution Guide**: See [docs/guides/contributing.md](docs/guides/contributing.md)

### Research Collaboration

We're always interested in collaborating with:
- **Research Institutions**: Joint research projects and publications
- **Industry Partners**: Real-world applications and deployments
- **Educational Organizations**: Curriculum development and teaching resources
- **Open Source Projects**: Integration and cross-project collaboration

---

<div align="center">

**🧠 Active InferAnts** - Bridging the gap between theoretical Active Inference and practical AI applications through multi-language implementation and rigorous validation.

*Built with ❤️ by the Active Inference research community*

[⬆️ Back to Top](#-active-inferants)

</div>

## InstituteOS sidecar

The [repository sidecar](.aii/README.md) documents the project's `aii-sidecar/v1`
metadata. The [tracked configuration](.aii/config.yaml) records the category,
maturity, ecosystem relations, key artifacts, provenance, and portable tasks.

## Active Inference Skills

See the [repository skill bundle](skills/README.md) for portable procedures, their source revisions, and installation instructions.
