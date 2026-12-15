---
name: obsidian-simulink-extract
description: Extract static structure and referenced MATLAB dependencies from .slx or .mdl models into a readable processed package.
---

# Obsidian Simulink Extract

Create a readable, self-describing processed package for a Simulink model before `obsidian-derived-import`. Static extraction describes structure and direct dependencies; it does not prove model behavior.

Use PowerShell 7.5 or later for source protection. Package checks use Python 3 with PyYAML available under `python -I -B`. Resolve scripts from this skill directory. Model inspection and artifact generation require a suitable MATLAB/Simulink environment.

## Inputs And Boundaries

- Require an exact `.slx` or `.mdl` source anywhere under the current vault’s `raw/` (including project folders), a staging path outside the vault, and the requested extraction depth. Infer the vault from the current project when safe.
- Read vault `AGENTS.md` and inspect the source path. `wiki/index.md` is not needed for extraction.
- Treat `raw/` as immutable. Never save, convert, upgrade, rename, or modify the model or referenced source files.
- Write only to the confirmed processed output path. Do not import into `derived/` or write Wiki pages in this skill.
- Do not overwrite an existing output package unless the user confirmed the exact conflict action.
- Use a MATLAB/Simulink-capable tool for model operations. If unavailable, complete safe source inspection and report the precise blocked step.

## Choose The Mode

### Static extraction

Use for model hierarchy, block types, signal routes, parameters, masks, callbacks, referenced models, data dictionaries, and directly referenced `.m` files. Read:

- [references/static-extraction.md](references/static-extraction.md)
- [references/model-source-and-m-code-analysis.md](references/model-source-and-m-code-analysis.md) for source identity and preflight before loading, and for MATLAB dependencies as needed
- [references/simulink-package-v1.md](references/simulink-package-v1.md) before writing metadata

An explicit request naming the source, output, and extraction scope authorizes the reversible static extraction when preflight finds no conflict. Ask before execution only when paths, scope, callback risk, or overwrite behavior remain material and unresolved.

### Simulation or behavior extraction

Use only when the user explicitly requests a run, waveforms, logged signals, or behavior conclusions. Read [references/simulation-workflow.md](references/simulation-workflow.md) and obtain a separate confirmation for the concrete run scenario before executing simulation. Static extraction authorization does not authorize model execution.

## Source Protection

Run `scripts/inspect-model-source.ps1` before any model load. Record format, container clues, compatibility risks, and callback indicators. For a load-based path use `scripts/verify-source-immutability.ps1` with the same `-VaultRoot`, fresh temporary `-ManifestPath` outside raw/derived/wiki and exact `-SourcePaths` in both modes.

1. Before loading, run `-Mode Snapshot` for the selected original model, confirmed direct dependencies and explicitly requested reference files within raw. Check the returned paths include that exact model. Hashing a file grants no execution permission.
2. Minimize callbacks and avoid update, compile, save or conversion unless the confirmed mode requires it. Record any late discoveries and coverage limits per the source preflight reference.
3. Even on error, close only models opened for this task without saving and run `-Mode Verify`. Require a passing result before claiming source protection. Report changes or missing files and stop on failure without restoring or rebasing the affected originals.

If preflight identifies an unsafe or unsupported source, do not load it. Report what static container evidence remains available.

## Package And Completion

Generate only the planned artifacts. Record reasons in `checks.md`, compute status after generation, then run `scripts/validate-simulink-package.ps1 -PackagePath <output> -VaultRoot <vault>` per the [shared v1 contract](references/simulink-package-v1.md). Report unresolved findings and never certify an unchecked package.

Continue through source immutability verification, package QA, status computation, and a final report. Finish when every planned artifact is `generated`, `skipped`, or `failed` with an explanation, the source state is verified, and the package status agrees with its contents. Do not stop after producing the first Markdown file.
