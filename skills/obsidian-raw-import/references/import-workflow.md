# Raw Import Workflow

Read this reference when scanning, planning, executing, or reporting a raw import.

## Classification

Honor the user's explicit target within the vault's permitted raw layout. Otherwise classify by purpose and the relationships between files. Use extensions as supporting evidence. Keep clearly related files together, including scripts, parameters, documentation and images. A shared folder alone does not establish a project. Mark material uncertainty as `needs review`.

Use the vault's existing names first. These are example destinations for the default layout. Suggest optional categories only when needed and list each new folder in the plan.

| Content | Target |
| --- | --- |
| Paper, thesis, review or proceedings article | `raw/papers/` |
| Patent application or grant | `raw/patents/` (optional) |
| Course, conference or technical slides | `raw/slides/` |
| Manual, datasheet, platform or operating document | `raw/documents/` |
| Standalone simulation model and supporting files | `raw/models/` |
| Schematic or PCB design and supporting files | `raw/circuits/` (optional) |
| Complete project with a shared learning, design or experiment goal | `raw/projects/` (optional) |
| Figures, screenshots, audio or video | `raw/media/` |
| Dataset and its data dictionary | `raw/datasets/` |
| Saved web page or web clip | `raw/web-clips/` |
| Book, textbook or handbook | `raw/books/` |

Preserve project-relative paths when the user selected the project. A request for one file does not expand to the entire project. A storage category alone does not establish an ingest workflow.

## Plan

Determine the exact source and destination of every file and check for conflicts before presenting the plan.

- For individual or mixed items, show source, classification and exact target per item. Include evidence, confidence or notes when they affect the decision.
- For a coherent project or batch with a clear mapping, show the scanned source scope, file count, destination root and how relative paths map. Identify exceptions separately. Keep the per-file mapping available for review.

Summarize ready items and proposed new folders. Identify conflicts, exclusions and uncertain items explicitly. Ask once for confirmation of the complete plan unless the exact unchanged plan is already confirmed. Confirmation covers only the reviewed file set. Do not include files added later.

## Confirmed Copy

1. Copy only confirmed files and create only confirmed target folders.
2. Preserve filenames and internal relative paths for directory imports and related file sets. Use literal-path operations. Do not split, reorganize or merge projects or versions without explicit approval.
3. Check every destination before copying. Never overwrite existing files.
4. Verify each source-target pair with `verify-copy-fidelity.ps1` immediately after copy.
5. Keep going through the confirmed list unless a failure could affect later items.

Report verified, failed, skipped, conflicting, and uncertain files separately. If any planned files were omitted or failed verification, report the actual coverage and identify the gaps. Do not claim the entire project was imported.

## Derived Triage

Assess verified imports by readability and intended use. Group similar recommendations and call out exceptions. Explain the benefit and suggested method only where relevant.

- Readable PDFs, Markdown, text or tabular files and clear images usually need no conversion.
- Consider OCR for scans, layout-aware extraction for complex formulas or tables, and conversion for office documents or web captures that cannot be read reliably.
- Recommend `obsidian-simulink-extract` when model structure is needed. For a project, focus on the files relevant to the intended analysis.

If a destination recommendation is needed, follow the vault rules and the mapping in `obsidian-derived-import`. Leave generation, import of derived artifacts and Wiki ingest to their separate workflows.
