# Wiki Write Contract

This file is the single source of truth for planning, confirmation, allowed write paths, boundary protection, index/log handling, and post-write verification used by `obsidian-ingest-to-wiki`.

## Contents

1. Preconditions
2. Canonical write plan
3. Directory and route resolution
4. Confirmation and stage transition
5. Write-boundary snapshot
6. Write execution
7. Post-write verification
8. Failure handling

## 1. Preconditions

- Resolve the requested outcome using the current vault rules and `source-routing-and-incremental.md`.
- Identify one source, an approved batch, or the included evidence for an explicit synthesis. Keep source identities and relevant evidence maps separate.
- Read `AGENTS.md`, `wiki/index.md`, relevant existing notes, the applicable reading references, and `wiki-page-standards.md`.
- Resolve titles and aliases. An individual literature task defaults to one main content page per paper or patent application. Related candidates are not automatic targets.
- For synthesis, trace material claims through existing notes to original sources or actual run records, and inspect the parts needed for the new judgment.
- Stop unsupported source types and unresolved source-identity conflicts.
- Before presenting a plan for write confirmation, ask whether the evidence already inspected supports the core content promised if the user approves now. Continue accessible reading needed for that content. Report an unavailable or unreported fact with its effect on the claim. If missing evidence prevents the requested outcome, identify the blocker rather than offering that outcome for approval.

## 2. Canonical Write Plan

Show the smallest concrete plan sufficient to review the action. Add source-type, code, image or comparison detail only where it changes the decision or evidence boundary.

```text
任务类型与核心问题：
来源单元或明确来源集合：
实际读取范围、输入层及来源基线：

拟写核心判断、证据状态与来源限制：
验证方式：
```

Use one path/action table. Give each file an exact path, action and purpose. Record the coverage decision for `wiki/index.md` and any relevant lower-level index, the proposed log entry and each required attachment. Note necessary parent directories alongside their files.

For planned figure embeds, identify the source figure or panel where applicable, a source-appropriate anchor (including the exact PDF page for PDF sources), the exact asset path, target note and placement, and evidence use. If a crop is needed, list the separate derived stage and its exact source and output paths, including any required directories. Record any fallback that needs approval, such as an exact source-page link. Skip this addition when no figure-specific action or substantive limitation affects the plan.

Source baselines may include raw, derived, and existing Wiki inputs; all remain read-only except exact planned output files. Preserve the original-source chain. Do not require a candidate inventory or a whole-page maturity score for every task.

For an individual literature task, the content allowlist contains only its main literature note. Maintenance outputs include the log, required attachments and any confirmed index edits. A batch defaults to one main note per paper or patent application. Existing related pages may be linked without modification. List any additional content edit only under an explicit combined or synthesis request.

Later synthesis candidates can be stated briefly in the response with their question and evidence gap. They are excluded from the allowlist until a concrete synthesis plan is requested and confirmed.

Build `-AllowedWikiPaths` from confirmed create, edit and append actions only. Use exact vault-relative file paths without directories or wildcards. Include `wiki/log.md` and each attachment to be written. Include an index or backlink target only for a confirmed edit. Keep check-only paths out of the allowlist so the verifier protects their contents.

## 3. Directory And Route Resolution

Use declared vault routes, existing titles and index coverage. Do not rebuild an old taxonomy or create separate formula, concept or question directories merely because a reading template mentions them.

The exact plan may include parent directories required by its confirmed new files. An already authorized parent-directory creation does not need another confirmation. Follow current user and vault instructions; do not reintroduce a deleted local approval gate.

If a renamed path, conflicting route or unresolved target would materially change the plan, report expected versus actual paths and resolve the smallest necessary change before writing. Pure framework operations such as creating unrelated empty directories are outside ingest; do not silently expand a content task into them.

## 4. Confirmation And Stage Transition

- Selecting a source or identifying a synthesis candidate does not authorize writing it.
- Obtain confirmation for the concrete exact plan unless already confirmed in this task. Show the index decision, log entry, attachments and all content outputs.
- Confirmation remains valid while paths, actions, sources, attachments and material evidence decisions are unchanged. Continue execution without repeating it.
- A subsequent synthesis request starts a separately scoped plan; the user need not invoke this skill by name again. Do not rerun every previous full reading when a targeted evidence check is sufficient.
- An explicitly requested and confirmed combined literature-plus-synthesis plan can run as one task. Do not force a second approval for an unchanged already authorized synthesis.
- Re-plan only materially changed actions or evidence scope. Pure inspection, proposals, unsupported-source handling, no-op work and aborted writes do not update index or log.
- One exact confirmation may cover a separate PDF crop stage followed by Wiki ingest. In the crop stage, compare the output with the original page and verify with before-and-after SHA-256 and path inventories that existing protected files did not change and only the approved files and necessary directories were added. After that stage passes, take a fresh source and Wiki write baseline; keep derived paths out of `-AllowedWikiPaths`. Reusing an existing image does not need a derived stage.
- Minor crop margins, DPI, or compression adjustments need no new confirmation if the approved figure content, scope and evidence meaning stay the same and the user did not fix those parameters as approval limits. If a crop cannot be delivered but the write boundary is intact, use only an already approved fallback; do not write a broken embed or log the crop as successful. Boundary drift still requires the stop in Failure Handling.

## 5. Write-Boundary Snapshot

Take a fresh snapshot for the confirmed write scope. This example checks `wiki/index.md` without editing it. Add its path to `-AllowedWikiPaths` only for a confirmed index update.

```powershell
$ingestManifestPath = Join-Path `
    ([IO.Path]::GetTempPath()) `
    ("obsidian-ingest-{0}.json" -f [guid]::NewGuid())

& "<skill-root>\scripts\verify-write-boundaries.ps1" `
    -Mode Snapshot `
    -VaultRoot "<vault-root>" `
    -ManifestPath $ingestManifestPath `
    -AllowedWikiPaths @(
        "wiki/log.md",
        "wiki/<confirmed-page>.md"
    ) `
    -HashMode All `
    -RequireLogAppend
```

The script must protect:

- all files under `raw/`;
- all files under `derived/`;
- every `wiki/` file outside the confirmed allowlist;
- `AGENTS.md`;
- the directory structure under `raw/`, `derived/`, and `wiki/`, while allowing only parent directories required by confirmed new Wiki files.

Store the manifest in a temporary path outside `raw/`, `derived/`, and `wiki/`.

The verifier does not claim protection for `.git/`, `.obsidian/`, or `.codex-work/`, which may be changed by Git, Obsidian, or the runtime independently.

`HashMode Critical` is only a weaker high-confidence fallback for unusually large vaults. Never describe it as a full cryptographic guarantee.

## 6. Write Execution

- Write only confirmed Wiki files.
- Never modify `raw/` or `derived/`.
- Apply confirmed index edits when coverage, navigation, names, routing or summaries change. If a check-only index now needs editing, confirm the changed scope before writing it.
- Append one maintenance record to `wiki/log.md`.
- Never overwrite, truncate, reorder, or rewrite earlier log content.
- Do not perform unrelated cleanup.

## 7. Post-Write Verification

Run the write-boundary script in `Verify` mode and require `Pass: true`:

```powershell
& "<skill-root>\scripts\verify-write-boundaries.ps1" `
    -Mode Verify `
    -VaultRoot "<vault-root>" `
    -ManifestPath $ingestManifestPath
```

Then verify:

- target pages and attachments exist;
- `raw/` and `derived/` match the pre-write baseline;
- `AGENTS.md` matches the pre-write baseline;
- no unexpected raw, derived, or Wiki directory was added, removed, or moved;
- no Wiki file outside the allowlist changed;
- `wiki/log.md` preserves the complete pre-write bytes as an unchanged prefix;
- index coverage matches the completed write, planned index edits are present and check-only indexes remain byte-for-byte unchanged;
- source anchors resolve;
- internal links and local embeds resolve;
- planned bidirectional links are detectable;
- page role, reading coverage and material evidence changes match the plan;
- formulas render and define every variable;
- figures and tables state what claim they support;
- synthesis candidates remain unwritten unless included in the confirmed synthesis scope;
- default literature output contains only the main content note per paper or patent application, and additional content edits match an explicit combined request;
- omitted backlinks do not cause unauthorized edits;
- no orphan, ambiguous title, synonym duplicate, or low-value link was introduced;
- no unrelated source was processed.

For added or changed figures only, check the embed, adjacent caption, panel order where relevant, and the appropriate source anchor or link. Inspect actual display when the client is available; otherwise report static verification separately. Once the key figures in the current reading scope are accounted for and planned outputs and boundaries pass, stop. Do not reopen older notes, related papers, or an entire derived package to improve figure coverage.

Apply the type-specific verification additions from the selected source reference.

## 8. Failure Handling

Treat any nonzero verifier exit or `Pass: false` as boundary drift.

Report exact:

- added paths;
- removed paths;
- changed paths;
- suspected renames;
- unexpected Wiki changes;
- governance-file changes;
- unexpected directory changes;
- log append-only failure.

Stop immediately. Do not silently restore, overwrite, or repair affected files. Ask the user before any recovery action.
