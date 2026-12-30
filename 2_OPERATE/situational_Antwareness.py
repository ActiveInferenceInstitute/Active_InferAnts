import logging
from abc import ABC, abstractmethod
from collections.abc import Mapping
from typing import Any, Callable, Dict, List, Tuple

import matplotlib.pyplot as plt
import numpy as np
import seaborn as sns
from scipy.stats import entropy


class AgentVisualizer(ABC):
    """
    Enhances situational awareness by visualizing the internal state of ActiveInferenceAgent or its subclasses.
    Integrates simulation, execution, and rendering contexts for a comprehensive overview, adhering to Active Inference best practices.
    """

    def __init__(self, agent: Any, environment: Any = None) -> None:
        self.agent = agent
        self.environment = environment
        self._matrix_shapes: dict[str, tuple[int, ...]] = {}
        self._matrix_entries = 0
        self.required_attrs: List[str] = [
            "position",
            "influence_factor",
            "agent_params",
        ]
        self.matrices: List[str] = [
            "A_matrix",
            "B_matrix",
            "C_matrix",
            "D_matrix",
            "G_matrix",
            "F_matrix",
        ]
        self.agent_specific_info: Dict[str, Tuple[str, Callable]] = {
            "ActiveNestmate": ("Nestmate Config", lambda agent: agent.nestmate_config),
            "ActiveColony": ("Colony Config", lambda agent: agent.colony_config),
            "ActiveForager": (
                "Foraging Strategy",
                lambda agent: agent.foraging_strategy,
            ),
            "ActiveDefender": (
                "Defense Capabilities",
                lambda agent: agent.defense_capabilities,
            ),
        }
        self.visualization_dir = "agent_visualizations"
        self._setup_visualization_directory()

    def _setup_visualization_directory(self) -> None:
        import os

        if not os.path.exists(self.visualization_dir):
            os.makedirs(self.visualization_dir)

    def check_agent_attributes(self) -> bool:
        missing_attrs = [
            attr for attr in self.required_attrs if not hasattr(self.agent, attr)
        ]
        if missing_attrs:
            logging.error(
                f"Agent is missing required attributes: {', '.join(missing_attrs)}"
            )
            return False
        return True

    def log_basic_info(self) -> None:
        logging.info(
            f"Position: {self.agent.position} - The current position of the agent in the environment"
        )
        logging.info(
            f"Influence Factor: {self.agent.influence_factor} - A measure of the agent's influence on its surroundings"
        )
        logging.info(
            f"Agent Parameters: {self.agent.agent_params} - A dictionary of agent-specific parameters"
        )

    def _action_slices(self, name: str, tensor: np.ndarray) -> np.ndarray:
        """Expose one matrix per action without changing the agent's storage."""
        if name == "B_matrix":
            # InferAnts.initialize_matrices declares B[action, state, state].
            # This declaration also disambiguates equal action and state counts.
            params = getattr(self.agent, "agent_params", {})
            if (
                isinstance(params, Mapping)
                and "ACTION_MODALITIES" in params
                and "STATE_DIM" in params
            ):
                actions, states = params["ACTION_MODALITIES"], params["STATE_DIM"]
                if tensor.shape == (actions, states, states):
                    return tensor
                if tensor.shape != (states, states, actions):
                    raise ValueError("transition shape conflicts with agent parameters")
            elif tensor.shape[0] != tensor.shape[1] == tensor.shape[2]:
                # Only the trailing pair can be the square state transition.
                return tensor
        # The reference POMDP and other tensors use the last axis for actions.
        return np.moveaxis(tensor, -1, 0)

    def log_matrices_info(self) -> None:
        """Handle each vector, rectangular matrix or action tensor independently."""
        self._matrix_shapes.clear()
        self._matrix_entries = 0
        for name in self.matrices:
            try:
                raw = np.asarray(getattr(self.agent, name))
                if raw.ndim not in (1, 2, 3) or not raw.size or np.iscomplexobj(raw):
                    raise ValueError(
                        "expected a nonempty real vector, matrix or tensor"
                    )
                matrix = raw.astype(float, copy=False)
                slices = self._action_slices(name, matrix) if matrix.ndim == 3 else None
            except (AttributeError, ValueError, TypeError, OverflowError) as exc:
                logging.warning("Skipping %s: %s", name, exc)
                continue
            self._matrix_shapes[name] = matrix.shape
            self._matrix_entries += matrix.size
            logging.info("%s: shape %s, size %d", name, matrix.shape, matrix.size)
            if slices is not None:
                for action, values in enumerate(slices):
                    self._plot_slice(f"{name}_action_{action}", values)
            else:
                self._plot_slice(name, np.atleast_2d(matrix))

    def _plot_slice(self, name: str, matrix: np.ndarray) -> None:
        try:
            if not np.isfinite(matrix).all():
                raise ValueError("nonfinite matrix entries")
            self._visualize_matrix(name, matrix)
            self._analyze_matrix_properties(name, matrix)
        except (
            ValueError,
            TypeError,
            ArithmeticError,
            OSError,
            np.linalg.LinAlgError,
            RuntimeError,
        ) as exc:
            logging.warning("Skipping diagnostics for %s: %s", name, exc)

    def _visualize_matrix(self, matrix_name: str, matrix: np.ndarray) -> None:
        fig, ax = plt.subplots(figsize=(12, 10))
        try:
            sns.heatmap(matrix, annot=True, cmap="viridis", fmt=".2f", ax=ax)
            ax.set_title(f"{matrix_name} Visualization")
            fig.savefig(f"{self.visualization_dir}/{matrix_name}_visualization.png")
        finally:
            plt.close(fig)

    def _analyze_matrix_properties(self, matrix_name: str, matrix: np.ndarray) -> None:
        """Use singular values for signed matrices and row vectors alike."""
        matrix = np.atleast_2d(matrix)
        spectrum = np.linalg.svd(matrix, compute_uv=False)
        if not np.isfinite(spectrum).all():
            raise ValueError("nonfinite singular values")
        spectral_entropy = condition = None
        if spectrum[0] > 0:
            # Scale before summing to keep the normalization finite.
            relative = spectrum / spectrum[0]
            spectral_entropy = float(entropy(relative / relative.sum()))
            # Use the same relative tolerance as NumPy's default rank test.
            if relative[-1] > np.finfo(relative.dtype).eps * max(matrix.shape):
                condition = float(1.0 / relative[-1])
        logging.info(
            "%s singular-value entropy (nats)=%s, condition number=%s",
            matrix_name,
            spectral_entropy,
            condition,
        )
        self._visualize_matrix_properties(
            matrix_name, spectrum, spectral_entropy, condition
        )

    def _visualize_matrix_properties(
        self,
        matrix_name: str,
        spectrum: np.ndarray,
        spectral_entropy: float | None,
        condition: float | None,
    ) -> None:
        fig, (top, bottom) = plt.subplots(2, 1, figsize=(12, 8))
        try:
            top.bar(range(len(spectrum)), spectrum)
            top.set_title(f"{matrix_name} Singular Values")
            values = [
                spectral_entropy,
                np.log10(condition) if condition is not None else None,
            ]
            bottom.set_xticks(
                [0, 1], ["Singular-value entropy (nats)", "log10(condition number)"]
            )
            bottom.set_xlim(-0.5, 1.5)
            for index, value in enumerate(values):
                if value is None:
                    bottom.text(index, 0.0, "Undefined", ha="center", va="bottom")
                else:
                    bottom.bar(index, value)
            fig.tight_layout()
            fig.savefig(f"{self.visualization_dir}/{matrix_name}_properties.png")
        finally:
            plt.close(fig)

    def log_agent_specific_info(self) -> None:
        agent_type_name = type(self.agent).__name__
        if agent_type_name in self.agent_specific_info:
            info_title, info_extractor = self.agent_specific_info[agent_type_name]
            specific_info = info_extractor(self.agent)
            logging.info(
                f"{agent_type_name} Specific Information: {info_title}: {specific_info}"
            )
            self._visualize_agent_specific_info(agent_type_name, specific_info)

    def _visualize_agent_specific_info(self, agent_type: str, info: Any) -> None:
        plt.figure(figsize=(12, 8))
        if isinstance(info, dict):
            plt.bar(info.keys(), info.values())
        elif isinstance(info, (list, np.ndarray)):
            plt.plot(info)
        elif isinstance(info, str):
            plt.text(0.5, 0.5, info, ha="center", va="center", fontsize=12)
            plt.axis("off")
        plt.title(f"{agent_type} Specific Information Visualization")
        plt.savefig(f"{self.visualization_dir}/{agent_type}_specific_info.png")
        plt.close()

    @abstractmethod
    def integrate_situational_awareness(self) -> None:
        pass

    def visualize(self) -> None:
        logging.info("Starting visualization of agent internals and context.")
        if not self.check_agent_attributes():
            logging.error("Visualization aborted due to missing agent attributes.")
            return
        self.log_basic_info()
        self.log_matrices_info()
        logging.info("Total number of matrix entries: %d", self._matrix_entries)
        self.log_agent_specific_info()
        self.integrate_situational_awareness()
        self._generate_summary_report()
        self._visualize_agent_state_evolution()
        logging.info("Visualization process completed successfully.")

    def _generate_summary_report(self) -> None:
        report = f"""
        Agent Visualization Summary Report
        ==================================
        Agent Type: {type(self.agent).__name__}
        Position: {self.agent.position}
        Influence Factor: {self.agent.influence_factor}
        Total Variables: {len(self.required_attrs) + self._matrix_entries}
        Matrix Sizes:
        {self._get_matrix_sizes()}
        Agent-Specific Information:
        {self._get_agent_specific_summary()}
        """
        with open(f"{self.visualization_dir}/agent_visualization_report.txt", "w") as f:
            f.write(report)

    def _get_matrix_sizes(self) -> str:
        return "\n".join(
            f"  - {name}: {self._matrix_shapes.get(name, 'unavailable')}"
            for name in self.matrices
        )

    def _get_agent_specific_summary(self) -> str:
        agent_type_name = type(self.agent).__name__
        if agent_type_name in self.agent_specific_info:
            info_title, info_extractor = self.agent_specific_info[agent_type_name]
            return f"  - {info_title}: {info_extractor(self.agent)}"
        return "  No specific information available for this agent type."

    def _visualize_agent_state_evolution(self) -> None:
        """Visualizes the evolution of the agent's state over time."""
        if hasattr(self.agent, "get_state_history"):
            state_history = self.agent.get_state_history()
            plt.figure(figsize=(14, 10))
            for key, values in state_history.items():
                plt.plot(values, label=key)
            plt.title("Agent State Evolution Over Time")
            plt.xlabel("Time Steps")
            plt.ylabel("State Values")
            plt.legend()
            plt.grid(True)  # Added grid for better readability
            plt.savefig(f"{self.visualization_dir}/agent_state_evolution.png")
            plt.close()
        else:
            logging.warning(
                "Agent does not have a 'get_state_history' method. Skipping state evolution visualization."
            )


class ConcreteAgentVisualizer(AgentVisualizer):
    def integrate_situational_awareness(self) -> None:
        """Plot the running simulation only when the caller supplied its context."""
        if self.environment is None:
            return
        if hasattr(self.environment, "get_pheromone_levels"):
            self._visualize_environment(self.environment)
        self._analyze_environment_dynamics(self.environment)

    def _visualize_environment(self, environment: Any) -> None:
        fig, ax = plt.subplots(figsize=(14, 12))
        try:
            image = ax.imshow(
                environment.get_pheromone_levels(), origin="lower", cmap="terrain"
            )
            fig.colorbar(image, ax=ax)
            ax.set_title("Simulation Environment Pheromone Levels")
            fig.savefig(f"{self.visualization_dir}/environment_visualization.png")
        finally:
            plt.close(fig)

    def _analyze_environment_dynamics(self, environment: Any) -> None:
        if hasattr(environment, "get_resource_distribution"):
            resource_distribution = environment.get_resource_distribution()
            self._visualize_resource_distribution(resource_distribution)

        if hasattr(environment, "get_agent_density"):
            agent_density = environment.get_agent_density()
            self._visualize_agent_density(agent_density)

    def _visualize_resource_distribution(
        self, resource_distribution: np.ndarray
    ) -> None:
        plt.figure(figsize=(12, 10))
        sns.heatmap(resource_distribution, cmap="YlGnBu", annot=False)
        plt.title("Resource Distribution in Environment")
        plt.savefig(f"{self.visualization_dir}/resource_distribution.png")
        plt.close()

    def _visualize_agent_density(self, agent_density: np.ndarray) -> None:
        plt.figure(figsize=(12, 10))
        sns.heatmap(agent_density, cmap="Reds", annot=False)
        plt.title("Agent Density in Environment")
        plt.savefig(f"{self.visualization_dir}/agent_density.png")
        plt.close()


def create_agent_visualizer(agent: Any) -> AgentVisualizer:
    """
    Factory method to create an instance of ConcreteAgentVisualizer.

    Args:
        agent (Any): The agent instance to visualize.

    Returns:
        AgentVisualizer: An instance of ConcreteAgentVisualizer.
    """
    try:
        visualizer = ConcreteAgentVisualizer(agent)
        logging.info("ConcreteAgentVisualizer instance created successfully.")
        return visualizer
    except Exception as e:
        logging.error(f"Failed to create AgentVisualizer: {e}")
        raise
