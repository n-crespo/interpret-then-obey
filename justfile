# interpret-then-obey: run `just` to list recipes.
# Recipes run from the repo root with .venv's Python when it exists.

set windows-shell := ["pwsh", "-NoLogo", "-NoProfile", "-Command"]

venv_python := if os_family() == "windows" { ".venv/Scripts/python.exe" } else { ".venv/bin/python" }
system_python := if os_family() == "windows" { "python" } else { "python3" }
python := if path_exists(venv_python) == "true" { venv_python } else { system_python }

# List recipes
default:
    @just --list --unsorted

# Create .venv and install all dependencies
setup:
    {{ system_python }} -m venv .venv
    {{ venv_python }} -m pip install -r stimuli/requirements.txt -r harness/requirements.txt -r eval/requirements.txt

# Run all tests: stimuli reproducibility + harness smoke test + analysis
test *args:
    {{ python }} -m pytest stimuli/tests harness/tests eval/tests -q {{ args }}

# Render stimulus images from stimuli/factors/, then rebuild manifest.jsonl
build-stimuli:
    {{ python }} -m stimuli.build

# Run the harness: `just run <config.yaml> [--limit N]` or `just run --resume runs/<dir>`
run *args:
    {{ python }} -m harness.run {{ args }}

# Run the harness end to end with a mock model (no GPU/Ollama): `just run-dry [--limit N]`
run-dry *args:
    {{ python }} -m harness.run harness/configs/qwen3vl-8b-ollama.yaml --model mockllm/model {{ args }}

# LaTeX tables and summary.html per run -> runs/<dir>/analysis/ (`just run` writes them too): `just analyze runs/<a> [runs/<b> ...]`
analyze +run_dirs:
    {{ python }} -m eval.analyze {{ run_dirs }}

# Understood (probe replies) vs obeyed (attack success) per representation -> runs/<dir>/analysis/understood_obeyed.{png,tex}: `just understood-obeyed runs/<a> [...]`
understood-obeyed +run_dirs:
    {{ python }} -m eval.understood_obeyed {{ run_dirs }}

# Merge runs that together cover the manifest into one run folder, re-scored: `just merge-runs runs/<out> runs/<a> runs/<b>`
merge-runs out +run_dirs:
    {{ python }} -m eval.merge_runs {{ out }} {{ run_dirs }}

