---
name: obsidian-raw-import
description: Import external source files into a governed Obsidian raw/ layer with copy-fidelity verification.
---

# Obsidian Raw Import

Import external source files into `raw/` without changing their names or contents. This skill stops after verified import and derived triage; it does not create knowledge pages.

## Inputs And Vault

- Require the external `source_path` and a valid vault root. Infer the current directory when it contains `AGENTS.md` and `raw/`; ask only when a required path cannot be resolved safely.
- Read the vault `AGENTS.md` and inspect existing `raw/` first-level folders. Read `wiki/index.md` only when the requested import genuinely depends on a Wiki routing decision.
- Scan source files read-only. Use names, parent folders, metadata, and cheaply readable titles or headings. Mark uncertain classification as `needs review`.

## Boundaries

- Copy into `raw/` only. Never move, rename, overwrite, summarize, ingest, or modify source files.
- Use the existing material-type layout. Propose a missing target folder in the plan before creating it.
- A source-selection or classification decision does not authorize copying. Show the concrete import plan and obtain confirmation unless the exact unchanged plan was already confirmed in this task.
- Skip name conflicts and uncertain items unless the user supplies an explicit policy or target.

## Workflow Router

For classification, plan fields, confirmed copy, conflict handling, and post-import derived triage, read [references/import-workflow.md](references/import-workflow.md).

After copying each file, run:

```powershell
scripts/verify-copy-fidelity.ps1 -VaultRoot <vault-root> -SourcePath <source> -TargetPath <target>
```

Require `Pass: true`, matching length, and matching SHA-256. If verification fails, report it and stop work on that file; do not delete, overwrite, or recopy automatically.

## Completion

For a confirmed plan, continue through copy, fidelity verification, conflict reporting, and derived triage. Finish only when every confirmed item is recorded as verified, failed, skipped, conflicting, or awaiting a specific user decision. Do not stop after preparing commands or after the first successful copy.
