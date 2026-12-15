# Lint Maintenance Workflow

## Plan And Authorization

Expand only selected findings or explicit maintenance instructions. Re-read affected pages and the original evidence needed to establish the correction. Record exact files/actions, directory actions if any, evidence and old/new meaning, index action, append-only log entry and validation. A user selecting an ID is not an exact plan unless that ID already included the complete plan. An explicitly confirmed exact unchanged plan stays authorized; do not ask again.

Existing synthesis content can be corrected when the source directly establishes an error, missing citation or applicability condition. If the change requires new comparison, weighing conflicting evidence or forming/changing a research judgment, route that item to ingest. New synthesis pages also use ingest. Continue other independent confirmed maintenance. Repairing raw or derived leaves lint for the appropriate workflow.

List every deletion, rename, merge and directory action explicitly. Do not hide structural changes in a link repair. Follow current user and vault rules without restoring a deleted local approval gate. Governance changes are a separate explicit task; this repair verifier keeps `AGENTS.md` protected.

## Snapshot

Use `scripts/verify-repair-boundaries.ps1` with `-Mode Snapshot`, exact `-AllowedWikiPaths`, `-HashMode All` and `-RequireLogAppend`. Store the manifest outside raw/derived/wiki. Include `wiki/log.md`; include index only if its text changes.

The v2 snapshot protects source files, out-of-scope Wiki files, `AGENTS.md`, root/directory sets and the byte prefix of the log. Existing content-file allowlists also permit the new parent directories they require. For separately confirmed framework actions use exact `-AllowedCreatedWikiDirectories` and/or `-AllowedRemovedWikiDirectories`; a move is an explicitly planned removal plus creation. Directories must be strict descendants of wiki. Do not use directory paths as a file allowlist or allow raw/derived/governance changes.

Declared directory actions are checked for completion as well as scope. An explicitly removed directory cannot authorize removal of protected files within it. Old v1 manifests lack governance/directory protection: rebuild the snapshot before any mutation; do not reinterpret an old manifest as v2.

## Write And Verify

Write only the exact confirmed content and directory actions. Append a record only for actual successful maintenance; never rewrite log history. Do not normalize unrelated page metadata or create backlinks outside scope.

Run `-Mode Verify` using that manifest and require `Pass: true`. Check governance, source layers, file and directory scope, directory-action completion and log prefix. Then run the relevant scanner selection and inspect the actual semantic outcome. Recheck only what changed or remains uncertain; passing checks do not justify expanding the task.

If verification fails, stop and disclose exact added, removed or changed files/directories, suspected moves and log-prefix errors. Do not widen the allowlist, silently roll back or repair protected data. If a source check invalidates one proposed correction, report it and continue only unaffected independently authorized work.
