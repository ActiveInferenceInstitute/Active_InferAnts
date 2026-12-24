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
    result = run_port(tmp_path, "Shell", "bash", "awk")
    assert result.returncode == 0, result.stderr
    assert result.stderr == ""
    assert result.stdout.count("Selected action: ") == 5
    assert "completed successfully" in result.stdout


@pytest.mark.parametrize(
    ("setting", "value", "message"),
    [
        ("INITIAL_BELIEFS", "0.5 0.5", "2 beliefs"),
        ("INITIAL_BELIEFS", "0.5 0.5 0.5 0.5", "the prior sums to 2"),
        ("OBSERVATIONS", "1 2 4", "observation 4"),
    ],
)
def test_shell_port_refuses_inconsistent_configuration(
    tmp_path, setting, value, message
):
    if shutil.which("awk") is None:
        pytest.skip("awk is not installed")
    port = tmp_path / "Shell"
    shutil.copytree(LANGUAGES / "Shell", port)
    with (port / "config.sh").open("a") as config:
        config.write(f'export CONFIG_{setting}="{value}"\n')
    result = subprocess.run(
        ["bash", "run.sh"], cwd=port, capture_output=True, text=True, timeout=300
    )
    assert result.returncode != 0
    assert message in result.stderr
    assert "completed successfully" not in result.stdout
