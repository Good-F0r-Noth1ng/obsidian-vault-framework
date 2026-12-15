# Static Simulink Extraction

## Preflight And Plan

Inspect the source container before loading. The plan states the exact model, output package, extraction depth, screenshot set, direct dependency scope, callback risk, existing-output conflicts, and whether load-based inspection is needed.

Static extraction may include:

- top-level hierarchy, block paths and block types;
- ports, lines, signal names and subsystem boundaries;
- visible or evaluable parameters, with unresolved expressions preserved;
- referenced models, libraries, dictionaries and direct MATLAB dependencies;
- model callbacks, mask initialization clues and source-risk notes;
- selected screenshots when requested.

Do not recursively analyze every transitive MATLAB dependency unless the user requests it. Do not execute arbitrary callbacks to discover values.

## Core Artifacts

Declare all five core files in the [shared v1 contract](simulink-package-v1.md).

Conditional artifacts may include:

```text
model_structure.json
model_params.md
code_analysis.md
images/
```

`full.md` is the readable entry point. It should link to the other generated artifacts and explain source state, extraction depth, model structure, dependencies, unresolved values, structural findings, limitations, and next verification steps.

Use relative Markdown image links such as `![Top level](images/top_level.png)`. Add an embed only when the image exists and is nonempty.

## Evidence Boundary

Static artifacts may support claims about files, blocks, parameters, interfaces and visible connections. They do not support stability, performance, waveform, convergence, control quality, or successful execution claims. Record structural warnings in `checks.md`; model-health warnings do not lower package integrity when the report itself was generated successfully.

## QA

Verify source immutability, nonempty required text files, all declared paths, conditional status keys, explanations for skipped or failed outputs, readable links, dependency classifications, and agreement between declared and recomputed package status.
