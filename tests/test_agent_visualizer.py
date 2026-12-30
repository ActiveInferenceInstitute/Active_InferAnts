"""Matrix diagnostics preserve each agent's transition layout in local plots."""

from pathlib import Path
from types import SimpleNamespace

import matplotlib.pyplot as plt
import numpy as np
import pytest
from environment import Environment
from situational_Antwareness import ConcreteAgentVisualizer


def test_summary_survives_rectangular_vector_tensor_and_bad_slice(
    tmp_path, monkeypatch, caplog
):
    monkeypatch.chdir(tmp_path)
    original_figures = plt.get_fignums()
    transitions = np.stack([np.eye(4), np.roll(np.eye(4), 1, axis=0)], axis=-1)
    agent = SimpleNamespace(
        position=(1, 2),
        influence_factor=0.4,
        agent_params={},
        A_matrix=np.arange(12).reshape(3, 4),
        B_matrix=transitions,
        C_matrix=np.array([-1.0, 0.0, 2.0]),
        D_matrix=np.zeros(4),
        G_matrix=np.array([[np.nan]]),
        F_matrix=np.diag([-2.0, 2.0]),
        get_state_history=lambda: {"reward": [0.1, 0.5]},
    )
    figures = {}

    def capture(figure, filename, *args, **kwargs):
        figures[Path(filename).name] = figure
        for axis in figure.axes:
            for bar in axis.patches:
                if hasattr(bar, "get_height"):
                    assert np.isfinite(bar.get_height())

    monkeypatch.setattr(plt.Figure, "savefig", capture)
    visualizer = ConcreteAgentVisualizer(agent)
    visualizer.visualize()
    report = Path(
        visualizer.visualization_dir, "agent_visualization_report.txt"
    ).read_text()
    assert "A_matrix: (3, 4)" in report and "B_matrix: (4, 4, 2)" in report
    assert "G_matrix" in caplog.text
    assert "G_matrix_properties.png" not in figures
    for name in (
        "A_matrix",
        "B_matrix_action_0",
        "B_matrix_action_1",
        "C_matrix",
        "D_matrix",
        "F_matrix",
    ):
        assert f"{name}_visualization.png" in figures
        assert f"{name}_properties.png" in figures
    for action in range(2):
        heatmap = figures[f"B_matrix_action_{action}_visualization.png"].axes[0]
        values = heatmap.collections[0].get_array()
        np.testing.assert_array_equal(values.reshape(4, 4), transitions[:, :, action])
    assert "agent_state_evolution.png" in figures
    assert plt.get_fignums() == original_figures


@pytest.mark.parametrize(
    "axis, states, declared",
    [(0, 4, True), (-1, 4, True), (0, 4, False), (0, 2, True), (-1, 2, False)],
)
def test_transition_diagnostics_preserve_action_labels_and_state_axes(
    tmp_path, monkeypatch, axis, states, declared
):
    monkeypatch.chdir(tmp_path)
    actions = np.arange(2 * states**2).reshape(2, states, states)
    tensor = np.moveaxis(actions, 0, axis).copy()
    params = {"ACTION_MODALITIES": 2, "STATE_DIM": states} if declared else {}
    visualizer = ConcreteAgentVisualizer(
        SimpleNamespace(agent_params=params, B_matrix=tensor)
    )
    visualizer.matrices = ["B_matrix"]
    plots = {}
    monkeypatch.setattr(visualizer, "_plot_slice", plots.__setitem__)
    visualizer.log_matrices_info()

    assert list(plots) == ["B_matrix_action_0", "B_matrix_action_1"]
    for index, values in enumerate(plots.values()):
        np.testing.assert_array_equal(values, actions[index])
    assert visualizer._matrix_shapes["B_matrix"] == tensor.shape
    np.testing.assert_array_equal(tensor, np.moveaxis(actions, 0, axis))


def test_inconsistent_transition_shape_does_not_block_other_plots(
    tmp_path, monkeypatch, caplog
):
    monkeypatch.chdir(tmp_path)
    agent = SimpleNamespace(
        agent_params={"ACTION_MODALITIES": 2, "STATE_DIM": 4},
        B_matrix=np.zeros((3, 4, 4)),
        C_matrix=np.arange(3),
    )
    visualizer = ConcreteAgentVisualizer(agent)
    visualizer.matrices = ["B_matrix", "C_matrix"]
    plots = {}
    monkeypatch.setattr(visualizer, "_plot_slice", plots.__setitem__)
    visualizer.log_matrices_info()
    assert "transition shape conflicts" in caplog.text
    assert list(plots) == ["C_matrix"]


@pytest.mark.parametrize(
    "matrix, expected_entropy, expected_condition",
    [
        (np.diag([-1.0, 1.0]), np.log(2), 1.0),
        (np.array([[1.0, 0, 0], [0, 0, 0]]), 0.0, None),
        (np.zeros((2, 2)), None, None),
        (np.array([-3.0, 4.0]), 0.0, 1.0),
    ],
)
def test_entropy_and_condition_use_the_singular_spectrum(
    tmp_path, monkeypatch, matrix, expected_entropy, expected_condition
):
    monkeypatch.chdir(tmp_path)
    visualizer = ConcreteAgentVisualizer(object())
    plots = []
    monkeypatch.setattr(
        visualizer, "_visualize_matrix_properties", lambda *args: plots.append(args)
    )
    visualizer._analyze_matrix_properties("diagnostic", matrix)
    name, values, entropy, condition = plots[0]
    assert name == "diagnostic"
    np.testing.assert_allclose(
        values, np.linalg.svd(np.atleast_2d(matrix), compute_uv=False)
    )
    if expected_entropy is None:
        assert entropy is None
    else:
        assert entropy == pytest.approx(expected_entropy)
    assert condition == expected_condition


def test_optional_environment_uses_live_pheromones_and_releases_figure(
    tmp_path, monkeypatch
):
    monkeypatch.chdir(tmp_path)
    environment = Environment(4, 3, seed=2)
    environment.deposit_pheromone(1, 2, 0.5)
    before = plt.get_fignums()
    visualizer = ConcreteAgentVisualizer(object(), environment=environment)
    visualizer.integrate_situational_awareness()
    assert Path(visualizer.visualization_dir, "environment_visualization.png").is_file()
    assert plt.get_fignums() == before


def test_failed_plot_closes_the_figure_and_allows_the_next_matrix(
    tmp_path, monkeypatch, caplog
):
    monkeypatch.chdir(tmp_path)
    before = plt.get_fignums()
    agent = SimpleNamespace(A_matrix=np.eye(2), B_matrix=np.eye(2))
    visualizer = ConcreteAgentVisualizer(agent)
    names = []

    def save(figure, name):
        if "A_matrix" in name:
            raise OSError("controlled failure")
        names.append(Path(name).name)

    monkeypatch.setattr(plt.Figure, "savefig", save)
    visualizer.log_matrices_info()
    assert "controlled failure" in caplog.text
    assert names == ["B_matrix_visualization.png", "B_matrix_properties.png"]
    assert plt.get_fignums() == before
