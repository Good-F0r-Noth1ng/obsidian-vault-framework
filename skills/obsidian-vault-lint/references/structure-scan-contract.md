# Structure Scan Contract

Use `scripts/scan-vault-structure.ps1 -VaultRoot <vault> -Scope Full|Wiki|Simulink`.

- `Full`: source-layer directory comparison, Wiki structure and package declarations.
- `Wiki`: Wiki links, resources, anchors and reachability.
- `Simulink`: package metadata only.

Optional `-WikiPaths` is an exact list of vault-relative or absolute files/directories inside wiki. It applies to the Wiki part of Full/Wiki and is rejected with Simulink-only scope. Omission retains whole-Wiki behavior. A selected existing empty directory is valid. Missing paths, non-Markdown file targets and escaped paths fail instead of silently changing selection. This is structural selection, not a semantic classifier or automatic role inference.

For a literature check, set `$scanner` to the script path, `$vaultRoot` to the current vault root and `$literaturePath` to the verified literature directory. Set `$synthesisPath` to the verified synthesis directory only when it exists and is in scope, otherwise set it to `$null`. Directory selection includes descendants.

```powershell
$wikiPaths = @($literaturePath)
if ($synthesisPath) { $wikiPaths += $synthesisPath }
& $scanner -VaultRoot $vaultRoot -Scope Wiki -WikiPaths $wikiPaths
```

The scanner builds whole-Wiki title, anchor and link context to resolve selected references, incoming links and index reachability. `selection` identifies requested paths, effective target files and structural context files. Counts and Wiki findings concern target-source pages, not unrelated context defects. Context warnings describe missing navigation infrastructure when it prevents a selected assessment. Full with a Wiki selection still explicitly performs its raw/derived and package sections; their findings remain in their own scope.

## Output

Require `schema_version: obsidian-vault-lint-scan/v1` and `scan_status: completed`. Exit zero means a completed scan, not zero defects; configuration/execution failures return status failed and exit 2. The command only emits JSON and does not create reports, metadata or caches.

- `selection`: requested paths, effective Wiki targets, structurally read context and their counts.
- `counts.findings`: all machine findings; `defects` and `pending_verification` distinguish classifications. Semantic improvement/synthesis candidates are not machine defects.
- `structure`: source-layer inventory, selected reachability and low-connectivity clues.
- `links`: selected broken/ambiguous references and unverified anchors.
- `simulink_packages.items`: package declarations and recomputed integrity results.
- `findings`: stable rule IDs, severity, `finding_type`, object, path, evidence and suggested action.
- `warnings`: unverified target anchors or incomplete structural context.

Missing derived counterparts are inventory information: not every raw item needs processing. A derived-only category is pending source-mapping review, not automatic permission to create raw files. Unknown schemas and unrecognized explanations remain explicitly pending checks; they must not be described as proven data corruption.

## Link Semantics

Ignore fenced and inline code examples. Parse Obsidian links, aliases including table-escaped pipes, page embeds, heading/block anchors and Markdown images. Resolve exact Wiki-relative pages first, then only an unambiguous basename. Keep page, resource and source references distinct.

Validate an anchor only after resolving its page. Do not emit a second missing-anchor defect for a missing page. Unsupported complex anchors remain pending warnings. Resolve raw/derived/wiki resources from the vault and other resources from the source page.

For Obsidian wikilinks and embeds under raw/ or derived/, check the exact path and also try a .md file when the final name has no extension. Keep explicit extensions, Markdown images and literal inline source paths exact. Check each literal, URL-decoded and inferred candidate against the vault boundary before probing it. Deduplicate matches and report distinct existing targets as ambiguous.

Compute global transitive index reachability using structural context, then report only selected formal pages. Keep wiki/log.md as a required file and a valid link target. Exclude it from formal unreachable defects and ignore its historical outgoing references for link checks, incoming counts and index reachability. Low connectivity is a semantic clue, not a mandatory backlink or synthesis requirement. Selected empty folders produce no missing-content issue.

## Failure And Reporting

Disclose failed and unverified checks; never replace a scanner failure with a health claim. Preserve raw rule evidence, group related causes in the human report, and assign conversational LINT IDs after semantic interpretation. The scanner cannot certify technical formulas, reading coverage, user mastery or method performance.
