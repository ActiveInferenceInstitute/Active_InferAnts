"""Load report and follow-up definitions for local behavior contracts."""

import ast
import importlib.util
import json
import logging
import os
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def load_phase(monkeypatch, phase, name):
    path = ROOT / phase / f"{name}.py"
    module_name = f"_ants_contract_{phase}_{name}"
    spec = importlib.util.spec_from_file_location(module_name, path)
    module = importlib.util.module_from_spec(spec)
    monkeypatch.setitem(sys.modules, module_name, module)
    spec.loader.exec_module(module)
    return module


def load_definitions(relative, **values):
    path = ROOT / relative
    tree = ast.parse(path.read_text(encoding="utf-8"), filename=str(path))
    nodes = [
        node
        for node in tree.body
        if isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef, ast.ClassDef))
    ]
    namespace = {
        "__name__": "_ants_definition_contract",
        "__file__": str(path),
        "os": os,
        "json": json,
        "logging": logging,
        "logger": logging.getLogger("ants_contract"),
    }
    namespace.update(values)
    future = ast.ImportFrom(
        module="__future__", names=[ast.alias(name="annotations")], level=0
    )
    module = ast.fix_missing_locations(
        ast.Module(body=[future, *nodes], type_ignores=[])
    )
    exec(compile(module, str(path), "exec"), namespace)
    namespace.update(values)
    return namespace
