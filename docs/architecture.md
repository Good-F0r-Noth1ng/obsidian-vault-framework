# How a source becomes knowledge

A source can support several questions. Keep the original once, give each detailed result one home, and link it wherever it helps. [Vault governance](../AGENTS.md) defines permissions.

## From capture to a note

1. Identify the selected files. Preserve project-relative paths and copy confirmed originals into `raw/`. Verify each copy before relying on it.
2. Read a clear original directly. When layout, image quality or file format impedes reading, request a separate conversion or extraction. Inspect the resulting package before importing it into `derived/`.
3. Treat a matched original and reading aid as one source. Locate prior notes by identifier, title and aliases, including archived entries. For a batch, track evidence and gaps separately for each item.
4. Choose the page by its purpose, confirm the smallest file list, then write and verify. A new finding can strengthen an existing paragraph without changing the page type.
5. Review structure with a scoped scan. Confirm suspected defects against the evidence before planning repairs.

### Source categories

The starter mirrors `books`, `datasets`, `documents`, `media`, `models`, `papers`, `slides` and `web-clips` under both source layers. Mirror the first level when adding a category. Add `patents`, `projects` or `circuits` only if needed. Localized names work when the vault declares their roles. Storage alone does not imply support for automatic interpretation. Saved web clips currently have no ingest contract.

A fictional paper might have an original at `raw/papers/reservoir.pdf` and a reading aid at `derived/papers/reservoir.pdf/full.md`. Retain the source extension to distinguish files with the same stem. For existing packages, check the original filename, project, title, identifier and content before proposing a duplicate. Preserve existing metadata. Create missing metadata only for a verified match and an approved file.

| Reading aid | Evidence decision |
| --- | --- |
| Reliable | Read it first and check the original for exact values or contested wording. |
| Partially reliable | Use intact portions and verify the uncertain range locally. |
| Unreliable | Stop relying on affected content. State what the original can establish. |
| Absent | Use the original if readable. Identify any blocked claim before proposing conversion. |

### One example across four sections

Suppose a fictional article compares two ways to estimate a tank's water level. The literature note records what the authors measured, the relevant figure and the range actually read. A learning note may explain the estimation method. A project note may specify a local replication plan. Only an executed run with settings and observations merits a run record. If a second source uses a different sampling interval, an explicitly requested synthesis compares the conditions before judging which estimate is better. Do not automatically create all these pages.

## Page and template guide

| Question | Home | Starting template |
| --- | --- | --- |
| How does this work? | `wiki/01-learning/` | [Learning](../templates/learning-note.md) |
| What did we design and why? | `wiki/02-projects/` | [Project](../templates/project.md) |
| What happened when we ran it? | `wiki/02-projects/` | [Experiment](../templates/experiment.md) |
| What did this source establish? | `wiki/03-literature/` | [Source](../templates/source-note.md) |
| Which conclusion survives comparison? | `wiki/04-synthesis/` | [Synthesis](../templates/synthesis.md) |

Use the [concept](../templates/concept.md) and [question](../templates/question.md) outlines only when a standalone explanation helps. Translate headings and custom fields as needed. Keep native `tags` and `aliases`. A paper can progress from screening through selective or complete reading on one page. For patents, distinguish versions by publication number within the same application.

## Cross-project reference

When an agent works in a separate repository, the vault's rules may be outside its project instruction path. The [optional global instructions](../README.md#optional-cross-project-vault-reference) give it a starting point.

| Layer | Responsibility |
| --- | --- |
| Personal agent instructions | Identify the private vault and when a read-only lookup is useful. Keep the actual path local. |
| Vault governance and index | Read `AGENTS.md` for evidence and permission rules, then follow `wiki/index.md` to the relevant notes. |
| Optional skills | Apply the appropriate workflow when a task calls for import, ingest, audit or extraction. A lookup alone authorizes no changes. |

For example, a previous reservoir experiment used a 100 ms sampling interval. The current project specifies 20 ms. Reuse the earlier comparison method if it still applies, identify the source note in the private response, and use 20 ms for the new plan. Check a run record before claiming the new test actually ran. Leave the vault and its log unchanged.

## Existing vaults

The four folders are defaults for new vaults. Keep working routes in existing vaults. If a migration is requested, inventory files, agree on moves and check links, embeds, aliases and index coverage afterward. Never replace an existing index or log with the starter copies.

| Earlier folder | Suggested destination |
| --- | --- |
| `00-home` | `wiki/index.md` and useful section indexes |
| `01-concepts`, `02-methods`, `06-learning-notes` | `01-learning`, or `02-projects` for a project-specific implementation |
| `03-source-notes` | `03-literature` for papers and patents, otherwise route by purpose |
| `04-projects`, `05-experiments` | `02-projects` with run records linked to the corresponding project |
| `07-questions` | Original page for local questions, `04-synthesis` for sustained comparisons |
| `08-writing` | `04-synthesis` for comparisons, a separate writing area only when needed |

## How verification works

The [write contract](../skills/obsidian-ingest-to-wiki/references/wiki-write-contract.md) and [repair workflow](../skills/obsidian-vault-lint/references/repair-workflow.md) use snapshots and exact allowed paths. Store manifests outside the evidence layers. Use full hashes by default. A reduced check must be disclosed. Verify byte-preserving log append, protected files and directory changes. A post-write check detects drift and cannot prevent it.

For [structure scans](../skills/obsidian-vault-lint/references/structure-scan-contract.md), `Wiki` checks navigation and references, `Full` adds layer mapping and package checks, and `Simulink` selects package checks only. Separate confirmed defects from pending evidence and optional improvements. A completed scan does not validate a scientific claim.

## Optional model workflow

Preflight the selected model and direct dependencies before loading. Keep extraction in an approved staging location. Use the [shared package contract](../skills/obsidian-simulink-extract/references/simulink-package-v1.md) for extraction, import, ingest and lint. Compare declared and computed status and review pending checks. Block imports when validation cannot run or `BlockImport` is true. A degraded package needs explicit acceptance of the listed limitations. Never infer simulation success from package completeness.
