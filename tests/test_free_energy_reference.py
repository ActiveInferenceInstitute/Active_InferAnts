"""Check the language ports against the free energies in FREE_ENERGY.md.

Each port prints one line per cycle of the reference model. A port is skipped when its
tools are missing, or when it downloads packages and LANGUAGE_PORT_DOWNLOADS is not 1.
"""

import os
import platform
import re
import shutil
import subprocess
import sys
from importlib.util import find_spec
from math import log

import pytest
from test_language_ports import LANGUAGES, run_port

sys.path.insert(0, str(LANGUAGES))
import free_energy_reference as reference  # noqa: E402

# Directory: tools its run.sh needs on Linux
PORTS = {
    "Ada": ["gnatmake"],
    "Assembly": ["nasm", "cc"],
    "C": ["gcc"],
    "COBOL": ["cobc"],
    "CSharp": ["dotnet"],
    "Clojure": ["clojure"],
    "CommonLisp": ["sbcl"],
    "Cpp": ["cmake", "make", "c++"],
    "Crystal": ["crystal"],
    "D": ["ldc2"],
    "Dart": ["dart"],
    "Elixir": ["elixir", "mix"],
    "Erlang": ["erl", "erlc"],
    "FSharp": ["dotnet"],
    "Fortran": ["gfortran"],
    "Golang": ["go"],
    "Groovy": ["groovy"],
    "Haskell": ["ghc"],
    "Java": ["javac"],
    "JavaScript": ["npm"],
    "Julia": ["julia"],
    "Kotlin": ["kotlinc"],
    "Lua": ["lua"],
    "MATLAB": ["octave"],
    "Nim": ["nim"],
    "OCaml": ["ocaml"],
    "ObjectiveC": ["clang", "gcc", "gnustep-config"],
    "Odin": ["odin"],
    "PHP": ["php"],
    "Pascal": ["fpc"],
    "Perl": ["perl"],
    "PowerShell": ["pwsh"],
    "Prolog": ["swipl"],
    "R": ["Rscript"],
    "Racket": ["racket"],
    "Ruby": ["ruby"],
    "Rust": ["cargo"],
    "SQL": ["sqlite3"],
    "Scala": ["scalac", "scala"],
    "Scheme": ["guile"],
    "Shell": ["bash", "awk"],
    "Solidity": ["npm"],
    "Swift": ["swift"],
    "Tcl": ["tclsh"],
    "TypeScript": ["npm"],
    "V": ["v"],
    "Zig": ["zig"],
}
DOWNLOADS = {"JavaScript", "Rust", "Solidity", "TypeScript"}
# Ports that do not compute the free energies; their READMEs say so.
EXCEPTIONS = {"Brainfuck", "Jock"}

NUMBER = r"-?\d+\.\d+"
LIST = rf"\[({NUMBER}(?:, {NUMBER})*)\]"
CYCLE = re.compile(
    rf"Cycle (\d+): Observation=(\d+), VFE=({NUMBER}), EFE={LIST}, "
    rf"Action=(\d+), Beliefs={LIST}"
)


def parse_cycles(output):
    return [
        {
            "cycle": int(cycle),
            "observation": int(observation),
            "action": int(action),
            "vfe": float(vfe),
            "efe": [float(g) for g in efe.split(", ")],
            "beliefs": [float(q) for q in beliefs.split(", ")],
        }
        for cycle, observation, vfe, efe, action, beliefs in CYCLE.findall(output)
    ]


def assert_matches_reference(output):
    found = parse_cycles(output)
    expected = list(reference.run())
    assert len(found) == len(expected), output
    for number, (cycle, row) in enumerate(zip(found, expected, strict=True), 1):
        observation, vfe, efe, action, beliefs = row
        assert (cycle["cycle"], cycle["observation"]) == (number, observation)
        assert cycle["action"] == action
        assert cycle["vfe"] == pytest.approx(vfe, abs=1e-4)
        assert cycle["efe"] == pytest.approx(efe, abs=1e-4)
        assert cycle["beliefs"] == pytest.approx(beliefs, abs=1e-4)


def test_reference_vfe_is_the_surprise_of_each_observation():
    """For the exact posterior, F = -ln p(o)."""
    prior = reference.D
    for observation, vfe, _, action, beliefs in reference.run():
        row = reference.A[observation - 1]
        evidence = sum(a * p for a, p in zip(row, prior, strict=True))
        assert vfe == pytest.approx(-log(evidence))
        prior = reference.predict_beliefs(beliefs, action)


def test_reference_vfe_is_lowest_at_the_posterior():
    posterior = reference.update_beliefs(reference.D, 1)
    lowest = reference.variational_free_energy(posterior, reference.D, 1)
    for other in ([0.25] * 4, [0.7, 0.1, 0.1, 0.1], [0.55, 0.1, 0.1, 0.25]):
        assert reference.variational_free_energy(other, reference.D, 1) > lowest


def test_reference_efe_is_minus_pragmatic_and_epistemic_value():
    """Risk plus ambiguity, rearranged with an information gain computed by Bayes."""
    a, c = reference.A, reference.C
    log_norm = log(sum(2.718281828459045**x for x in c))
    beliefs = reference.update_beliefs(reference.D, 1)
    for action in (1, 2):
        predicted = reference.predict_beliefs(beliefs, action)
        pragmatic = epistemic = 0.0
        for o, row in enumerate(a):
            q_o = sum(p * q for p, q in zip(row, predicted, strict=True))
            pragmatic += q_o * (c[o] - log_norm)
            posterior = [p * q / q_o for p, q in zip(row, predicted, strict=True)]
            epistemic += q_o * sum(
                x * log(x / q) for x, q in zip(posterior, predicted, strict=True)
            )
        assert epistemic > 0
        assert reference.expected_free_energy(beliefs, action) == pytest.approx(
            -(pragmatic + epistemic)
        )


def test_reference_script_prints_what_the_document_shows():
    result = subprocess.run(
        [sys.executable, LANGUAGES / "free_energy_reference.py"],
        capture_output=True,
        text=True,
        check=True,
    )
    assert_matches_reference(result.stdout)
    assert result.stdout in (LANGUAGES / "FREE_ENERGY.md").read_text(encoding="utf-8")


def test_the_check_rejects_a_wrong_number():
    lines = subprocess.run(
        [sys.executable, LANGUAGES / "free_energy_reference.py"],
        capture_output=True,
        text=True,
        check=True,
    ).stdout
    with pytest.raises(AssertionError):
        assert_matches_reference(lines.replace("VFE=0.6524", "VFE=0.6534"))
    with pytest.raises(AssertionError):
        assert_matches_reference(lines.partition("\n")[2])


def test_every_language_has_a_check_or_a_stated_exception():
    directories = {path.parent.name for path in LANGUAGES.glob("*/run.sh")}
    assert directories == set(PORTS) | EXCEPTIONS | {"Python"}
    for name in EXCEPTIONS:
        readme = (LANGUAGES / name / "README.md").read_text(encoding="utf-8")
        assert "FREE_ENERGY.md" in readme


@pytest.mark.parametrize("name", sorted(PORTS))
def test_port_matches_the_reference(tmp_path, name):
    if name == "Assembly" and (
        sys.platform != "linux" or platform.machine() != "x86_64"
    ):
        pytest.skip("the NASM port links x86-64 Linux ELF objects")
    if name in DOWNLOADS and os.environ.get("LANGUAGE_PORT_DOWNLOADS") != "1":
        pytest.skip("downloads packages; set LANGUAGE_PORT_DOWNLOADS=1 to run it")
    result = run_port(tmp_path, name, *PORTS[name])
    assert result.returncode == 0, result.stdout + result.stderr
    # Zig's demo writes to the standard error stream.
    assert_matches_reference(result.stdout + result.stderr)


def test_python_port_matches_the_reference(tmp_path):
    for package in ("matplotlib", "scipy"):
        if find_spec(package) is None:
            pytest.skip(f"{package} is not installed")
    port = tmp_path / "Python"
    shutil.copytree(LANGUAGES / "Python", port)
    result = subprocess.run(
        [sys.executable, "Student_Teacher.py"],
        cwd=port,
        capture_output=True,
        text=True,
        timeout=300,
    )
    assert result.returncode == 0, result.stderr
    assert_matches_reference(result.stdout)
