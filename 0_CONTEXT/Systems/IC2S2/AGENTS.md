# AGENTS.md — IC2S2

> Agent guidance for the `0_CONTEXT/Systems/IC2S2` directory.

## Purpose

International Conference on Computational Social Science related materials and Active Inference analysis of social systems.

## Directory Contents

- 📁 `Output/` — Generated outputs
- 📄 `ToDo.md` — Development task list
- 📄 `log.txt` — Execution log (kept in the GitHub release `large-files-v1`, not in git; fetch with `scripts/fetch_release_assets.sh`)
- 📄 `main.py` — Main entry point
- 📄 `setup.py` — Package setup
- 📄 `utils_active_inference.py` — Active Inference utility functions
- 📄 `utils_agents.py` — Agent definition utilities
- 📄 `utils_analysis.py` — Analysis utilities
- 📄 `utils_data.py` — Data handling utilities
- 📄 `utils_math.py` — Mathematical utilities
- 📄 `utils_visualizing.py`

## Agent Instructions

- Maintain the modular utility architecture (utils_*.py pattern).
- Ensure `utils_active_inference.py` and `utils_math.py` mathematical functions are correct.
- Track `Output/` data provenance.
- Follow the repository's CC BY-NC-ND 4.0 license.
- Keep all documentation synchronized with actual contents.

## Quality Checklist

- [ ] All files documented and up-to-date
- [ ] README.md and SPEC.md synchronized with this AGENTS.md
