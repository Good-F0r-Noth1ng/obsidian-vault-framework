# Source Routing And Incremental Ingest

## Resolve Sources

Use metadata, mirrored paths, basename, title, DOI, chapter marker, model identity or content to identify the raw source and its derived reading layer. Without metadata, compare independent identifying details in the available files and check the task-relevant content against the raw source. Proceed with a unique match and record any limit on scope or anchors. Resolve ambiguity that affects identity or the requested scope before making dependent claims. A matched pair is one logical source.

Choose the reading guide by the material’s purpose and evidence type. Use project context and paths to locate sources, including related files kept inside projects. A common folder alone neither establishes one source unit nor expands the requested scope.

For a batch, keep each logical source separate. For an explicit synthesis, identify the included sources and existing notes, their relevant claims, inspected ranges, and original evidence links. Record missing evidence instead of silently expanding the corpus. Do not require every synthesis to contain a fixed number of papers or to repeat every previous full reading.

## Derived Reliability

- `reliable`: identity and task-relevant content agree; use as the main reading layer.
- `partially reliable`: read unaffected sections and check raw where uncertainty affects claims.
- `unreliable`: systematic corruption, wrong order, source mismatch, or critical omissions; stop using it as the main layer.
- `absent`: read raw directly when practical; do not require unnecessary conversion.

Record why reliability applies to the inspected scope. Check raw locally for precision or conflicts; source identity and prior notes do not certify extraction completeness.

## Reading Documentation And Slide Packages

For a MinerU-style documentation or slide package, read any metadata for provenance, completeness and known issues. Read `full.md` for the main text. Use available layout, block or content lists for page anchors and images for evidence that depends on layout or figures. When both an origin copy and a preview exist, identify which preserves the source layout from metadata or comparison with the raw file. Verify precise values and discrepancies against the raw source. Inspect optional artifacts only when present and relevant. If the available source requires conversion to be read, report the limitation and seek authorization for a separate derived workflow.

## Route By Page Purpose

Resolve the destination from the current vault's `AGENTS.md` and `wiki/index.md`. Check existing titles, aliases and coverage. Honor any transitional routing in the vault. Ordinary ingest does not migrate sections or move existing pages to match a proposed layout.

| Outcome | Page role | Default scope |
| --- | --- | --- |
| transferable knowledge, derivation or independent model study and preparation | learning note | one coherent topic |
| design, implementation, preparation, reproduction or troubleshooting for a specific project | project note | one main note per project, even before a run |
| documented execution, including an observed failure | experiment record or a brief result in the project note | one reproducible run or a coherent series |
| analysis of one paper or patent application | literature note | one main note per source |
| explicitly requested independent comparison or sustained research question across sources | synthesis | one independently useful judgment |

Use [project-ingest.md](project-ingest.md) for project-level work and experiment records. Comparing configurations within a project can stay local. A collection of files does not require synthesis. A single run can stand alone. A chapter or model group can support a topic note. A review paper still receives one literature note unless synthesis is explicitly requested.

Keep verified formulas and explanations in the relevant note with variables, conventions, conditions and evidence. Keep local doubts in their original context. Do not create formula, concept, question, writing, or research-direction directories merely to follow a generic example.

If a vault has different routes, use its declared page roles. If no unambiguous route exists, propose a minimal exact path and resolve the material ambiguity before writing. Directory presence alone does not establish page purpose.

## Two-Stage Literature And Synthesis

An individual literature task may link existing notes, but only its main content page plus normal index, log and necessary attachments belong in the default write plan. Candidates for later comparison may be mentioned without creating or updating another content page.

For subsequent synthesis, use `synthesis-ingest.md` and a new exact plan. Include any proposed backlink edits to literature or learning pages in that plan. An unchanged prior confirmation remains valid for its original scope; it does not authorize newly discovered targets or evidence changes. A combined task can execute once its combined exact scope has been confirmed.

## Incremental Updates

1. Search by identity and content across the vault’s active and archived literature locations. Keep one main note per paper or patent application and follow local archival rules. Rereading does not authorize a move. For a project, find its existing main note and relevant run records, including any held in a previous location.
2. Identify changed anchors, reading coverage, evidence, and affected claims. Reuse verified material when its source, version and conditions still apply. Recheck changed dependencies and the conclusions they affect.
3. Preserve stable headings, block IDs, links and unrelated text.
4. Update evidence-qualified conclusions in place. Record superseded or narrowed claims instead of silently erasing their context.
5. Modify other pages only when independently necessary and explicitly included in the plan.
6. Check index coverage and append the successful maintenance entry.

Do not reclassify, split, rename, or reopen unrelated pages merely because they contain a relevant term or stronger evidence is now available.
