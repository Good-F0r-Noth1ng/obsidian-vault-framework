# Vault governance

Apply the user's instructions and the active vault's rules. This framework contains public scaffolding. Never copy private notes or source material into a public checkout. Use [the architecture guide](docs/architecture.md) for routing and [the publication checklist](docs/publishing.md) for framework releases.

## Evidence and permissions

- `raw/` holds original evidence. Copy only approved items, preserve filenames and project paths, and verify length and SHA-256. Never overwrite, move, rename or delete an existing original. On a collision, skip it and report the conflict.
- `derived/` holds rebuildable reading aids. Match each package to one original. Preserve existing metadata. OCR, conversion, extraction, repair and import each need an explicit scope. A request to read or take notes grants none of these permissions.
- `wiki/` holds the reader's knowledge. During ingest and maintenance, treat both source layers as read-only. Keep traceable references instead of duplicating a full source.
- Questions, inspection and audit are read-only by default. Use `inbox/` for temporary capture and `archive/` for inactive material only if useful. Neither permits moving originals.

## Route the work

| Task | Skill | Permitted destination |
| --- | --- | --- |
| Preserve external files | `obsidian-raw-import` | Confirmed new files in `raw/` |
| Import existing artifacts | `obsidian-derived-import` | Confirmed package in `derived/` |
| Write or update knowledge | `obsidian-ingest-to-wiki` | Confirmed Wiki paths and attachments |
| Inspect or repair existing knowledge | `obsidian-vault-lint` | Read-only scan, then separately confirmed repairs |
| Inspect a Simulink model (optional) | `obsidian-simulink-extract` | Approved staging directory outside the vault |

Check the relevant layer layout first. Read `wiki/index.md` and related pages for knowledge tasks. Imports and extraction need the index only for a routing decision. Separate cross-layer actions and rebuild the source baseline after an authorized source change. Disclose missing tools or checks.

## Choose the smallest useful page set

| Purpose | Default location | Rule |
| --- | --- | --- |
| Learn a topic | `wiki/01-learning/` | Keep concepts, methods, derivations and local questions in context. |
| Develop a project | `wiki/02-projects/` | Maintain one main account of goals, decisions, versions and preparation. |
| Record an execution | `wiki/02-projects/` | Require conditions and observed results or diagnostics. Record brief runs inline and longer ones once, with links. |
| Read a paper or patent | `wiki/03-literature/` | Update one main note per paper or patent application. State versions and actual coverage. |
| Compare sources | `wiki/04-synthesis/` | Create an independent judgment only when requested. Recheck source evidence, comparability and limits. |

Resolve names and aliases in the active vault, including archives. Use its declared routes when customized. Never migrate folders during ordinary ingest. Templates are optional. Leave empty sections out.

## Judge the evidence

Identify each source and its inspected range. Classify the relevant reading aid as reliable, partially reliable, unreliable or absent. Use reliable sections and check the original for disputed passages, symbols, units, figures, versions and precise wording. Missing metadata alone does not establish unreliability. Pause affected claims when identification or evidence is unresolved.

Distinguish reported facts, interpretation, derivation, hypotheses and local observations. Use stable identifiers and precise anchors. Keep reading progress, confidence in individual claims, mastery and execution status separate. A planned run, build, static model or external waveform cannot establish local performance. Simulation needs a separately confirmed scenario.

## Control changes

1. Identify sources and the requested outcome. Selecting material or a repair ID alone does not authorize writing. Route new judgments to ingest.
2. Show exact paths, actions, source scope, evidence limits, attachments, index decision, log entry and verification plan as applicable. Obtain explicit approval. Reuse approval for an unchanged plan. Reconfirm material changes only.
3. For Wiki changes, snapshot the protected layers, governance, directories, log and out-of-scope files using the applicable skill. Use exact file paths, no wildcards. Write only the confirmed set.
4. Check index coverage after each successful Wiki write. Edit navigation only when coverage, names, routes or summaries change. Append to `wiki/log.md` only for successful changes. Preserve its prior bytes. Never log proposals, inspections, aborted work or no-ops.
5. Verify the boundary, source anchors, links, attachments and intended result. On unexpected changes, stop and report exact differences. Do not silently restore files or expand permissions.
