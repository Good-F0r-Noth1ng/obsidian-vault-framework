---
name: obsidian-derived-import
description: Import existing processed artifact sets into derived/ after matching them to raw sources and validating package integrity.
---

# Obsidian Derived Import

Copy already generated OCR, Markdown, previews, images, or extraction packages into `derived/` after identifying exactly one raw source. This skill does not create the artifacts it imports.

## Inputs And Vault

- Require `processed_path` and a vault root. Infer the current directory when it contains `AGENTS.md`, `raw/`, and `derived/`; ask only when a required path remains unresolved.
- Read `AGENTS.md` and inspect `raw/` and `derived/` layout. `wiki/index.md` is not required for a derived import.
- Scan processed artifacts read-only. Do not convert, OCR, execute MATLAB, run simulation, extract content, or normalize metadata during classification.

## Boundaries

- Write only to `derived/`; copy rather than move; preserve artifact names.
- Do not import raw sources or write Wiki pages.
- Do not overwrite unless the user confirmed an exact conflict policy.
- Preserve an existing `metadata.md` byte-for-byte. If its source identity conflicts or needs repair, stop that item and propose a separate metadata repair.
- A missing `metadata.md` may be created only when exactly one raw source is verified and the plan explicitly includes that new file.
- Show the exact import plan before copying and obtain confirmation unless that unchanged plan is already confirmed in the current task.

## Match And Plan

Read [references/import-workflow.md](references/import-workflow.md) for raw-source matching, target mapping, metadata classification, plan fields, copy verification, and reporting.

For a package declaring `artifact_type: simulink-model` or `generated_by: obsidian-simulink-extract`, also read [references/simulink-package-v1.md](references/simulink-package-v1.md) and run:

```powershell
scripts/validate-simulink-package.ps1 -PackagePath <processed-package> -VaultRoot <vault-root>
```

Follow the linked import decision, including `BlockImport` and pending checks. If the sibling `obsidian-simulink-extract` skill or Python with PyYAML is unavailable, mark that package unverified and block its import. Continue unrelated ordinary packages. Never run or repair the model here.

## Verify

After copying a confirmed artifact tree and before creating missing metadata, run:

```powershell
scripts/verify-tree-copy.ps1 -VaultRoot <vault-root> -SourceRoot <source> -TargetRoot <target> -HashMode All
```

Require `Pass: true`. Use `Critical` only when the user accepts the weaker result for an unusually large package. A failed verification blocks metadata creation and downstream ingest advice for that item.

## Completion

Continue a confirmed import through copy, tree verification, allowed metadata creation, package validation, and final classification. Finish only when each confirmed item is verified, failed, skipped, conflicting, blocked by contract, or awaiting a specific source-identity decision.
