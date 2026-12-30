"""Packaging, local gate selection and the documented transition tensor."""

import ast
import os
import re
import shutil
import subprocess
import tomllib
from pathlib import Path

import numpy as np
import pytest

ROOT = Path(__file__).resolve().parents[1]


def test_api_extra_and_lock_match_synchronous_drivers():
    drivers = {"redis", "pymongo", "elasticsearch", "neo4j"}
    unused = {"aioredis", "aiocache", "motor"}
    project = tomllib.loads((ROOT / "pyproject.toml").read_text())["project"]
    requirements = (ROOT / "requirements.txt").read_text().splitlines()
    lock = tomllib.loads((ROOT / "uv.lock").read_text())
    packages = {package["name"]: package for package in lock["package"]}
    api = packages[project["name"]]["optional-dependencies"]["api"]
    declared = project["optional-dependencies"]["api"]
    assert {requirement.split(">=")[0] for requirement in declared} == drivers
    assert {dependency["name"] for dependency in api} == drivers
    assert set(declared) <= set(requirements)
    assert unused.isdisjoint(line.split(">=")[0] for line in requirements)
    assert unused.isdisjoint(packages)


def test_only_setup_requires_the_qualified_uv(tmp_path):
    # An incompatible uv must never be called by help or a local test arm.
    shell = shutil.which("bash")
    if shell is None:
        pytest.skip("run.sh needs Bash")
    uv = tmp_path / "uv"
    uv.write_text('#!/bin/sh\necho called >> "$TRACE"\necho "uv 0.0.1"\n')
    uv.chmod(0o700)
    python = tmp_path / "python"
    python.write_text('#!/bin/sh\necho "$@"\n')
    python.chmod(0o700)
    trace = tmp_path / "trace"
    env = {
        "PATH": f"{tmp_path}{os.pathsep}{os.defpath}",
        "PYTHON": str(python),
        "TRACE": str(trace),
    }

    def run(*args):
        return subprocess.run(
            [shell, str(ROOT / "run.sh"), *args],
            env=env,
            cwd=tmp_path,
            text=True,
            capture_output=True,
            timeout=10,
        )

    local = run("--help", "test-fast")
    assert local.returncode == 0, local.stderr
    assert "Usage:" in local.stdout and "-m pytest" in local.stdout
    assert not trace.exists()
    setup = run("setup")
    assert setup.returncode == 2 and "0.13.6" in setup.stderr
    assert trace.read_text().splitlines() == ["called"]


def test_architecture_action_slices_match_reference_tensor():
    from Student_Teacher import StudentTeacherPOMDP

    previous = np.random.get_state()
    try:
        shape = StudentTeacherPOMDP(4, 3, 2, seed=0).B.shape
    finally:
        np.random.set_state(previous)
    assert shape == (4, 4, 2)
    architecture = ROOT / "docs" / "architecture"
    model = (architecture / "generative_model.md").read_text()
    flow = (architecture / "data_flow.md").read_text()
    for text in (model, flow):
        assert "B[s', s, a]" in text and "4×4×2" in text
    slices = re.findall(r"B\[:, :, (\d+)\] = (\[\[.*?\]\])", model, re.S)
    assert [int(index) for index, _ in slices] == list(range(shape[-1]))
    for _, values in slices:
        transition = np.array(ast.literal_eval(values))
        assert transition.shape == shape[:2]
        np.testing.assert_allclose(transition.sum(axis=0), 1)
