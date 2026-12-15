---
name: obsidian-vault-lint
description: Audit selected Obsidian content and evidence, distinguish defects from review or synthesis candidates, and perform precisely confirmed maintenance.
---

# Obsidian Vault Lint

Inspect existing structure, source traceability and knowledge quality. Findings do not authorize edits. Follow the current vault's `AGENTS.md` and page roles rather than restoring a historical taxonomy.

## Select Scope

Infer a vault from the current directory when its governance and layers identify it uniquely. Read `AGENTS.md`, the index for Wiki work, and relevant existing notes. Read log history only when continuity, supersession or repair needs it.

Keep three scopes separate: pages being assessed, related evidence read as context, and exact allowed writes in a later repair. A literature-deposition check defaults to the literature area plus the synthesis area if it exists. A literature-only request assesses only that area; related synthesis can be context. A theme/page request selects exact relevant paths. A whole-vault request covers all declared roles. Resolve roles from the vault's `AGENTS.md` and `wiki/index.md`, then verify the exact paths against the current directory tree. If a requested target is missing or ambiguous, report it without guessing a replacement or broadening the scope.

Use the narrowest useful scanner scope. `Wiki` checks Wiki structure; optional `-WikiPaths` limits assessed files while retaining the whole Wiki as structural resolution context. `Full` also checks source-layer mapping and Simulink packages; `Simulink` checks packages only. For an unqualified general vault audit, `Full` remains available. A scoped literature task does not default to a full package audit.

For declared Simulink packages, Full and Simulink scans use the sibling `obsidian-simulink-extract` validator and Python with PyYAML. If unavailable, report the incomplete scan. A separate Wiki scan may still assess navigation.

## Inspect Without Writing

Run [scripts/scan-vault-structure.ps1](scripts/scan-vault-structure.ps1); interpret it with [references/structure-scan-contract.md](references/structure-scan-contract.md). Check the schema and completion status; an exit code of zero means the scan completed, not that all findings are defects or the vault is healthy.

Read [references/semantic-review.md](references/semantic-review.md) for target content. Assess learning notes, project notes, actual run records, individual literature and synthesis by purpose. Read related raw/derived evidence locally when needed for a material judgment; report what was and was not checked. Do not re-read every source, generate derived material or run a model during lint. Read [references/simulink-package-validation.md](references/simulink-package-validation.md) when package results matter.

No synthesis page, a low link count, an empty approved directory or an intentionally deferred experiment is not inherently a defect. Do not create concept/formula/question pages from repeated terms. A candidate for comparison is not a proven research gap or a write instruction.

## Report And Route

Report scope and scan status, then distinguish confirmed defects, pending verification and optional improvement/synthesis candidates. The scanner's raw `findings` include classifications; do not count pending items or semantic candidates as confirmed defects. Keep stable conversational `LINT-###` IDs and state evidence, impact and next action. Group findings with the same root cause instead of presenting correlated warnings as independent failures. Do not invent problems to fill a report.

A synthesis candidate states the question, involved pages/anchors, current evidence, missing checks and why independent maintenance may help. New synthesis or renewed comparison that forms or changes a research judgment goes to `obsidian-ingest-to-wiki` under a requested and confirmed scope. If that skill is unavailable, describe the handoff; do not silently generate the content here.

Lint may maintain existing synthesis after source checks: correct demonstrable errors, restore omitted sources or explicit applicability conditions. If deciding the edit requires reweighing evidence or changing a research judgment, stop that item and route it to ingest. Continue other independently authorized repairs. Raw/derived repairs use their own workflows. For projects, use ingest for new project accounts or revised engineering judgments. Lint may repair directly evidenced facts and links within the confirmed scope.

## Confirmed Maintenance

Use [references/repair-workflow.md](references/repair-workflow.md). A selected ID alone does not establish an exact plan, but an already confirmed exact unchanged plan remains valid without another approval. Write only listed files and directory actions, append only actual successful maintenance to the log, and verify scope and outcome.

Pure inspection is read-only: no page or source edits, empty target pages, automatic reports, model runs or log entries. Save a report only when explicitly requested; disclose its target. Finish the requested audit with actionable findings and honest coverage, or a repair with completed checks or a specific blocker.
