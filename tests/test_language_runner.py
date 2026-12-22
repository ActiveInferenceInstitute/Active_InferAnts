"""Regressions for the multi-language runner documented in the README."""

import os
import shutil
import subprocess
import sys
from pathlib import Path

LANGUAGES = Path(__file__).resolve().parents[1] / "0_CONTEXT" / "Computer_Languages"


def run(command, cwd):
    return subprocess.run(
        [str(part) for part in command], cwd=cwd, capture_output=True, text=True
    )


def language_tree(tmp_path, exit_code=0):
    """A Git checkout holding the real runner scripts and one tiny language."""
    root = tmp_path / "repo" / "langs"
    (root / "Demo" / "output").mkdir(parents=True)
    for name in ("run_all.sh", "master_controller.py"):
        shutil.copy(LANGUAGES / name, root / name)
    (root / "languages.json").write_text(
        '{"languages": [{"name": "Demo", "directory": "Demo"}]}'
    )
    script = root / "Demo" / "run.sh"
    script.write_text(f"#!/bin/bash\necho demo ran\nexit {exit_code}\n")
    os.chmod(script, 0o755)
    (root / "Demo" / "output" / "figure.png").write_bytes(b"committed")
    run(["git", "init", "-q"], root.parent)
    run(["git", "add", "-A"], root.parent)
    return root


def test_runner_finds_languages_from_any_directory(tmp_path):
    root = language_tree(tmp_path)
    for args in (["run_all.sh", "demo"], ["run_all.sh"]):
        result = run(["bash", root / args[0], *args[1:]], tmp_path)
        assert "demo ran" in result.stdout
        assert result.returncode == 0
    for command in ("run", "test"):
        result = run([sys.executable, root / "master_controller.py", command], tmp_path)
        assert "demo ran" in result.stdout
        assert result.returncode == 0


def test_runner_reports_failure_and_unknown_language(tmp_path):
    root = language_tree(tmp_path, exit_code=3)
    controller = [sys.executable, root / "master_controller.py"]
    assert run([*controller, "test", "demo"], tmp_path).returncode != 0
    assert run([*controller, "run", "demo"], tmp_path).returncode != 0
    unknown = run(["bash", root / "run_all.sh", "nosuch"], tmp_path)
    assert unknown.returncode != 0
    assert "Unknown language" in unknown.stdout


def test_clean_keeps_committed_files(tmp_path):
    root = language_tree(tmp_path)
    generated = root / "Demo" / "output" / "new.png"
    generated.write_bytes(b"generated")
    result = run([sys.executable, root / "master_controller.py", "clean"], tmp_path)
    assert result.returncode == 0
    assert not generated.exists()
    assert (root / "Demo" / "output" / "figure.png").exists()


def test_clean_refuses_outside_git(tmp_path):
    root = language_tree(tmp_path)
    shutil.rmtree(root.parent / ".git")
    result = run([sys.executable, root / "master_controller.py", "clean"], tmp_path)
    assert result.returncode != 0
    assert (root / "Demo" / "output" / "figure.png").exists()
