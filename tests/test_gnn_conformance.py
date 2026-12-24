"""Conformance tests for the Active InferAnts Gaussian agent GNN specification.

The specification is validated with the pinned GNN revision when the GNN
checkout and a suitable interpreter are available; the structural and
specification-vs-agent checks always run so CI still guards the specification.
When ``GNN_ROOT`` selects a checkout explicitly (as CI does after provisioning
the pinned revision), an unusable checkout is a failure, never a skip.

The asymmetric Gaussian checkpoint compares the maintained Python package with
an independent Node.js conditioning oracle, not a maintained port. The
registered JavaScript, TypeScript, MATLAB and R agents update categorical
beliefs, and Julia's Gaussian Mountain Car model has dynamics and controls.
Every existing port in the language corpus is untested for this checkpoint and
excluded from Gaussian equivalence claims.
"""

from __future__ import annotations

import copy
import json
import os
import platform
import re
import shutil
import subprocess
import sys
from pathlib import Path

import numpy as np
import pytest

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from active_infer_ants import ActiveInferenceAgent
from gnn_conformance import (
    SPEC_PATH,
    ConformanceError,
    GnnUnavailable,
    canonical_model,
    check_conformance,
    extract_spec,
    pinned_revision,
)

# The whole module belongs to the `gnn` selection: `./run.sh gnn` provisions the
# pinned parser checkout and runs it, while `./run.sh test-fast` stays checkout-free.
pytestmark = pytest.mark.gnn

REQUIRED_SECTIONS = (
    "GNNSection",
    "GNNVersionAndFlags",
    "ModelName",
    "StateSpaceBlock",
    "Connections",
    "InitialParameterization",
    "Equations",
    "Time",
    "ActInfOntologyAnnotation",
    "ModelParameters",
    "Footer",
    "Signature",
)

CANONICAL_PIN = {
    "schema": "gnn-importer-pin/v1",
    "repository": "ActiveInferenceInstitute/Generalized_Notation_Notation",
    "tag": "v6.0.0",
    "commit": "574a43ed25670d52e1e6c0a8418ab25cb2f47041",
}


@pytest.fixture(scope="module")
def extracted_model() -> dict:
    try:
        return extract_spec()
    except GnnUnavailable as exc:
        if os.environ.get("GNN_ROOT"):
            pytest.fail(
                f"GNN_ROOT selects a checkout, but the pinned parser is unavailable: {exc}"
            )
        pytest.skip(f"pinned GNN checkout unavailable: {exc}")


def _pinned():
    """Read the pin with the shared reader, or skip without a GNN checkout."""

    try:
        return pinned_revision()
    except GnnUnavailable as exc:
        if os.environ.get("GNN_ROOT"):
            pytest.fail(
                f"GNN_ROOT selects a checkout, but the pinned parser is unavailable: {exc}"
            )
        pytest.skip(f"pinned GNN checkout unavailable: {exc}")


def test_pin_record_is_canonical() -> None:
    pin = _pinned()
    assert pin.schema == CANONICAL_PIN["schema"]
    assert pin.repository == CANONICAL_PIN["repository"]
    assert pin.tag == CANONICAL_PIN["tag"]
    assert pin.commit == CANONICAL_PIN["commit"]


def test_spec_declares_every_section() -> None:
    text = SPEC_PATH.read_text(encoding="utf-8")
    for section in REQUIRED_SECTIONS:
        assert f"## {section}" in text, f"missing section {section}"


def declared_dimensions() -> dict[str, tuple[int, ...]]:
    text = SPEC_PATH.read_text(encoding="utf-8")
    dimensions: dict[str, tuple[int, ...]] = {}
    for line in text.splitlines():
        match = re.match(
            r"^([A-Za-z_][A-Za-z0-9_]*)\[([0-9]+(?:\s*,\s*[0-9]+)*)\s*,type=",
            line.strip(),
        )
        if match:
            dimensions[match.group(1)] = tuple(
                int(part) for part in match.group(2).split(",")
            )
    return dimensions


def test_declared_dimensions_match_the_agent() -> None:
    dimensions = declared_dimensions()
    model = canonical_model()
    dimension = model["num_states"]
    for name in ("F", "H", "Q", "R", "prior_cov"):
        assert dimensions[name] == (dimension, dimension)
    for name in ("x", "y"):
        assert dimensions[name] == (dimension, 1)
    assert dimensions["prior_mean"] == (dimension,)


@pytest.mark.parametrize("arm", ("gnn", "test-full", "gate", "metrics"))
def test_full_arms_require_node_before_preparing_gnn(tmp_path: Path, arm: str) -> None:
    bash = shutil.which("bash")
    dirname = shutil.which("dirname")
    awk = shutil.which("awk")
    assert bash is not None and dirname is not None and awk is not None

    # Run the real entrypoint in a fresh directory with neither Node nor a GNN
    # pin. A preflight that ran after parser preparation would fail on the pin.
    # The uv version check comes first, so give it the version it asks for.
    runner = tmp_path / "run.sh"
    shutil.copyfile(Path(__file__).resolve().parents[1] / "run.sh", runner)
    (tmp_path / "dirname").symlink_to(dirname)
    (tmp_path / "awk").symlink_to(awk)
    version = re.search(r'^UV_GATE_VERSION="(.+)"$', runner.read_text(), re.MULTILINE)
    assert version is not None
    uv = tmp_path / "uv"
    uv.write_text(f"#!{bash}\necho 'uv {version.group(1)}'\n")
    uv.chmod(0o755)
    result = subprocess.run(
        [bash, str(runner), arm],
        env={"PATH": str(tmp_path), "PYTHON": sys.executable},
        capture_output=True,
        text=True,
        check=False,
        timeout=10,
    )
    assert result.returncode == 2, result.stderr
    assert "the Gaussian checkpoint requires Node.js 22, 24, or 26" in result.stderr
    assert "put node on PATH" in result.stderr


def test_the_gate_says_when_uv_is_missing(tmp_path: Path) -> None:
    bash = shutil.which("bash")
    dirname = shutil.which("dirname")
    assert bash is not None and dirname is not None

    runner = tmp_path / "run.sh"
    shutil.copyfile(Path(__file__).resolve().parents[1] / "run.sh", runner)
    (tmp_path / "dirname").symlink_to(dirname)
    result = subprocess.run(
        [bash, str(runner), "lint"],
        env={"PATH": str(tmp_path), "PYTHON": sys.executable},
        capture_output=True,
        text=True,
        check=False,
        timeout=10,
    )
    assert result.returncode == 127, result.stderr
    assert "found none on PATH" in result.stderr


def test_agent_canonical_model_and_asymmetric_update_conform(
    record_testsuite_property,
) -> None:
    assert len(check_conformance(canonical_model())) == 4
    record_testsuite_property(
        "gaussian_python_runtime",
        f"{platform.python_implementation()} {platform.python_version()}",
    )
    record_testsuite_property("gaussian_numpy_version", np.__version__)

    # Same (axis 0, axis 1, axis 2) order for x and y; H = I. Start each run
    # from the preferred-state Gaussian, not the agent's cached mu and pi.
    # Condition once, without learning or a time transition.
    prior_mean = np.array([2.0, -3.0, 1.0])
    observation = np.array([-5.0, 5.0, 6.0])
    # From the joint covariance of (x, y): Q = I/3, R = I/8, so the
    # conditioning gain Q(Q+R)^-1 is (8/11)I. The mean is prior_mean plus
    # that gain times (y - prior_mean); covariance is Q minus the gain times Q.
    expected_mean = np.array([-34.0, 31.0, 51.0]) / 11.0
    expected_variance = np.full(3, 1.0 / 11.0)

    def infer_once(prior_precision: float, sensory_precision: float) -> np.ndarray:
        agent = ActiveInferenceAgent(
            prior_precision=prior_precision,
            sensory_precision=sensory_precision,
            n_dims=prior_mean.size,
            seed=0,
        )
        agent.preferred[:] = prior_mean
        action = agent.infer(observation)
        assert agent.pi.shape == prior_mean.shape
        np.testing.assert_allclose(
            1.0 / agent.pi,
            expected_variance,
            rtol=0,
            atol=1e-12,
        )
        np.testing.assert_allclose(action, agent.mu, rtol=0, atol=1e-12)
        return agent.mu

    precisions = ((3.0, 8.0), (8.0, 3.0))
    node_requirement = (
        "The Gaussian checkpoint requires Node.js 22, 24, or 26. "
        "Install a supported LTS release from https://nodejs.org/ and put node on PATH."
    )
    node = shutil.which("node")
    if node is None:
        pytest.fail(node_requirement)

    result = subprocess.run(
        [node, str(Path(__file__).with_name("gaussian_checkpoint_oracle.mjs"))],
        input=json.dumps(
            [
                {
                    "prior_mean": prior_mean.tolist(),
                    "observation": observation.tolist(),
                    "prior_precision": prior,
                    "sensory_precision": sensory,
                }
                for prior, sensory in precisions
            ]
        ),
        stdout=subprocess.PIPE,
        text=True,
        check=True,
        timeout=10,
    )
    oracle = json.loads(result.stdout)
    runtime = oracle["runtime"]
    if not re.fullmatch(r"v(?:22|24|26)\.[0-9]+\.[0-9]+", runtime):
        pytest.fail(f"{node_requirement} Found {runtime}.")
    record_testsuite_property("gaussian_node_oracle_runtime", runtime)

    for index, ((prior, sensory), posterior) in enumerate(
        zip(precisions, oracle["posteriors"], strict=True)
    ):
        python_mean = infer_once(prior, sensory)
        np.testing.assert_allclose(
            posterior["variance"],
            expected_variance,
            rtol=0,
            atol=1e-12,
        )
        np.testing.assert_allclose(python_mean, posterior["mean"], rtol=0, atol=1e-12)
        if index == 0:
            np.testing.assert_allclose(python_mean, expected_mean, rtol=0, atol=1e-12)
            np.testing.assert_allclose(
                posterior["mean"],
                expected_mean,
                rtol=0,
                atol=1e-12,
            )
        else:
            # Reversed precisions preserve variance but must miss the mean.
            assert not np.allclose(python_mean, expected_mean, rtol=0, atol=1e-12)
            assert not np.allclose(posterior["mean"], expected_mean, rtol=0, atol=1e-12)


def test_mutated_model_is_rejected() -> None:
    model = copy.deepcopy(canonical_model())
    model["initial_parameterization"]["Q"] = [
        [1.0, 0.0, 0.0],
        [0.0, 1.0, 0.0],
        [0.0, 0.0, 1.0],
    ]
    with pytest.raises(ConformanceError, match="Q must be"):
        check_conformance(model)


def test_extraction_uses_schema_major_one(extracted_model: dict) -> None:
    assert extracted_model["extraction_schema_version"].startswith("1.")


def test_extracted_spec_conforms_to_the_agent(extracted_model: dict) -> None:
    assert len(check_conformance(extracted_model)) == 4
