# Model Source And MATLAB Code Analysis

## Contents

1. Source preflight
2. Callback stages
3. MATLAB code scope and classification
4. Code Analyzer boundaries
5. `code_analysis.md` contract
6. Metadata and failure rules

## Source Preflight

Run `scripts/inspect-model-source.ps1` before MATLAB loads a selected `.slx` or `.mdl`.

Require all of the following before showing a normal extraction plan:

- the selected original resolves to a file inside the current vault’s `raw/`, regardless of category
- the extension is `.slx` or `.mdl`
- the container is recognized for that extension
- `Simulink.MDLInfo` reads the fully qualified file without loading it
- `BlockDiagramType` is `Model`
- `BlockDiagramName` is non-empty
- load-time callbacks and risk findings were reviewed

Treat HTML, PDF, arbitrary ZIP files, empty files, and unrecognized text mislabeled as `.mdl` as `invalid`. Treat a valid model that requires conversion, upgrading, saving, or execution of unreviewed load-time callbacks as `blocked`.

The PowerShell container scan is heuristic. MATLAB/MCP evidence remains authoritative for model structure. A successful `Simulink.MDLInfo` call alone is insufficient when the returned block-diagram type is empty or invalid.

Use the exact vault-relative `source_path` as identity. Resolve the requested path or project context first. Ask only if candidates remain ambiguous. Equal names or hashes do not establish the same project. Before loading, check the full file path of any already loaded namesake. Never reuse a different model or close the user's session. If the identity conflicts, isolate the inspection or stop the load. Keep a working copy mapped to its original.

Separate confirmed dependencies from supporting documents in `dependencies.md`. Record external or unresolved dependencies and anything discovered after loading, including when it was identified. In `checks.md` state which originals had a pre-load baseline. A later hash cannot establish earlier integrity. If a critical input was uncovered, withhold affected claims and leave `source_immutability_status` at `not-checked` unless verification failed (`failed`). Only a new, safely scoped pass can establish full coverage for that pass.

## Callback Stages

Classify callbacks by when they can execute:

| Stage | Examples | Static-extraction rule |
|---|---|---|
| Load time | `PreLoadFcn`, `PostLoadFcn`, block `LoadFcn` | Review before `load_system`; block when unsafe or unresolved. |
| Open time | `OpenFcn` | Record; do not open the block or model unnecessarily. |
| Update or simulation time | `InitFcn`, `StartFcn`, `StopFcn`, initialization scripts | Record without executing; reassess in the separately confirmed simulation preflight. |
| Compile or algorithm time | S-Functions, MATLAB Function, Interpreted MATLAB Fcn | Record references; do not compile or execute during static code analysis. |

Do not equate a missing callback token with proof of safety. Record scanner limitations and unresolved content.

## MATLAB Code Scope And Classification

Analyze only `.m` files supported by verified evidence from a model block, model callback, mask, initialization reference, or another already verified dependency. Directory adjacency and file names are clues only.

Use these classifications:

- `matlab-s-function-level-1`: legacy `flag` dispatcher and `mdlInitializeSizes` style.
- `matlab-s-function-level-2`: `setup(block)` and registered block methods.
- `initialization-or-configuration-script`: workspace assignments or configuration calls used by a verified model reference.
- `plotting-or-postprocessing-script`: plotting, export, or postprocessing code that depends on simulation outputs or workspace variables.
- `referenced-matlab-function`: an ordinary function called by a verified MATLAB-function block, callback, or dependency.
- `unresolved`: evidence is insufficient or conflicting.

For S-Functions, extract static clues for function signature, continuous and discrete states, inputs, outputs, direct feedthrough, sample times, callback branches, and unresolved parameters. Do not evaluate `simsizes` or invoke the S-Function.

For initialization scripts, extract literal assignments, unit comments or unit clues, external dependencies, and risky operations. Label inferred units as clues.

For plotting scripts, list required workspace variables, expected figures, export calls, and encoding issues. Do not create figures.

## Code Analyzer Boundaries

Use the MATLAB Code Analyzer through the available read-only tool. Record every warning with line and column information when available.

Code Analyzer findings describe static code quality only. No warnings do not prove:

- the code runs with the model
- required workspace variables exist
- the algorithm is mathematically correct
- the simulation is correct
- the source encoding was decoded correctly

Record analyzer failure or unavailability explicitly. Never replace missing analyzer evidence with a fabricated clean result.

## `code_analysis.md` Contract

Generate one aggregate report per model package. Do not copy raw `.m` files into processed or derived locations.

Start with a table containing raw path, classification, verified reference, analyzer result, and execution status. Then create one section per file containing:

```text
raw path
SHA-256
encoding clue and confidence
classification and evidence
function signature
referencing model block or callback
inputs, outputs, states, and workspace variables
Code Analyzer findings with locations
file I/O, system, eval, dynamic execution, network, and hardware risks
whether executed: no
unresolved dependencies
evidence label
```

Use `MATLAB/MCP direct read`, `static text evidence`, `Codex inference`, or `human confirmation required` as evidence labels. Do not classify from a filename alone.

## Metadata And Failure Rules

Record source state with:

```yaml
source_format: slx
source_container_clue: slx-opc-zip
source_release:
source_model_version:
source_preflight_status: passed
model_load_status: not-attempted
source_immutability_status: not-checked
```

Use only `passed`, `blocked`, or `invalid` for `source_preflight_status`; `not-attempted`, `passed`, `blocked`, or `failed` for `model_load_status`; and `not-checked`, `passed`, or `failed` for `source_immutability_status`. Do not use `loaded-read-only`.

When analysis is confirmed, add:

```yaml
processing_depth:
  - matlab-code-static-analysis
conditional_artifacts:
  code_analysis.md: matlab-code-static-analysis
artifact_status:
  code_analysis.md: generated
```

Use `skipped` when no directly referenced `.m` file is found or the confirmed plan excludes analysis. Use `failed` when planned analysis cannot complete. Record each reason by exact artifact path in `checks.md` per the [shared contract](simulink-package-v1.md); do not silently omit `code_analysis.md`.
