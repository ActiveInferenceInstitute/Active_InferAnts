"""Run the language ports whose toolchains are installed.

The JavaScript port has its own suite: `npm test` in its directory.
"""

import re
import shutil
import subprocess
from pathlib import Path

import pytest

LANGUAGES = Path(__file__).resolve().parents[1] / "0_CONTEXT" / "Computer_Languages"


def run_port(tmp_path, name, *tools):
    """Run a copy of a port's run.sh, so that nothing is written to the checkout."""
    for tool in tools:
        if shutil.which(tool) is None:
            pytest.skip(f"{tool} is not installed")
    port = tmp_path / name
    shutil.copytree(LANGUAGES / name, port, dirs_exist_ok=True)
    return subprocess.run(
        ["bash", "run.sh"], cwd=port, capture_output=True, text=True, timeout=300
    )


def test_php_port_uses_valid_observations(tmp_path):
    result = run_port(tmp_path, "PHP", "php")
    assert result.returncode == 0, result.stdout + result.stderr
    assert "Warning" not in result.stdout + result.stderr
    beliefs = re.findall(r"Updated beliefs: \[(.+)\]", result.stdout)
    assert len(beliefs) == 10
    for row in beliefs:
        assert sum(map(float, row.split(","))) == pytest.approx(1, abs=0.002)


def test_perl_port_needs_only_core_modules(tmp_path):
    result = run_port(tmp_path, "Perl", "perl")
    assert result.returncode == 0, result.stdout + result.stderr
    assert result.stdout.count("Iteration ") == 10


def test_go_port_runs_both_programs(tmp_path):
    result = run_port(tmp_path, "Golang", "go")
    assert result.returncode == 0, result.stdout + result.stderr
    assert "Steps completed: 10" in result.stdout
    assert result.stdout.count("Agent behavior:") == 10


def test_shell_port_completes(tmp_path):
    result = run_port(tmp_path, "Shell", "bash", "bc")
    assert result.returncode == 0, result.stderr
    assert result.stderr == ""
    assert result.stdout.count("Selected Action: ") == 15
    assert "completed successfully" in result.stdout


def test_shell_port_refuses_inconsistent_configuration(tmp_path):
    port = tmp_path / "Shell"
    shutil.copytree(LANGUAGES / "Shell", port)
    config = port / "config.sh"
    source = config.read_text()
    assert source.count('"0.5 0.5"') == 1
    config.write_text(source.replace('"0.5 0.5"', '"0.25 0.25 0.25 0.25"'))
    if shutil.which("bc") is None:
        pytest.skip("bc is not installed")
    result = subprocess.run(
        ["bash", "run.sh"], cwd=port, capture_output=True, text=True, timeout=300
    )
    assert result.returncode != 0
    assert "4 beliefs" in result.stderr
    assert "completed successfully" not in result.stdout


def test_shell_port_normalizes_beliefs_with_a_consistent_configuration(tmp_path):
    port = tmp_path / "Shell"
    shutil.copytree(LANGUAGES / "Shell", port)
    script = port / "Active_Shellference.sh"
    source = script.read_text()
    assert source.count("run_simulation || exit 1") == 1
    script.write_text(source.replace("run_simulation || exit 1", ""))
    if shutil.which("bc") is None:
        pytest.skip("bc is not installed")
    result = subprocess.run(
        [
            "bash",
            "-c",
            "source ./Active_Shellference.sh; initialize_simulation;"
            "read -ra b <<< ${simulation[beliefs]}; read -ra p <<< ${simulation[preferences]};"
            "read -ra t <<< ${simulation[transition_probs]}; update_beliefs b p t;"
            "run_simulation",
        ],
        cwd=port,
        capture_output=True,
        text=True,
        timeout=300,
    )
    assert result.returncode == 0, result.stderr
    assert result.stderr == ""
    first, _, rest = result.stdout.partition("\n")
    # Predicted beliefs (0.7, 0.3) times preferences (0.7, 0.3), normalized.
    assert list(map(float, first.split())) == pytest.approx([0.49 / 0.58, 0.09 / 0.58])
    assert rest.count("Selected Action: ") == 15
    assert "Simulation completed" in rest
