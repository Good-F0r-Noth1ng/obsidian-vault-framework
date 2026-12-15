# Derived Import Workflow

## Source Matching

Match each artifact set to exactly one raw file. Start with valid metadata and use the material category, project and relative path, and full filename (including extension) to find candidates. For literature, include both active and archived originals. A matching name or stem alone is insufficient. Check the title, DOI or other identifying content as needed.

Pause only the affected item if the source is missing or ambiguous, the metadata conflicts with the source, or resolving the issue requires editing existing metadata. Mark uncertainty as `needs review`.

## Target Mapping

Before choosing a new target, look for an existing package for the same source within the relevant derived category and project. Consider folders named with or without the source extension and verified short names. Archiving or restoring an original does not require moving its derived package.

- If the trees are verified identical, skip the copy and report the existing target.
- If contents differ, equivalence is unverified, or multiple targets are plausible, preserve existing files and report the difference or uncertainty. Do not silently merge, overwrite or create a second copy. Confirm any update or conflict action explicitly.

For a new target, honor an explicit permitted destination. Otherwise match the raw top-level category under `derived/` and retain meaningful project and classification paths. Follow the local naming convention, defaulting to the full source filename. Keep the extension to distinguish same-stem files of different formats. Propose a short name if path length is a problem. Avoid temporary export identifiers in the target folder name. Preserve all names and relative paths inside the package.

## Metadata Classification

- `missing`: no metadata file.
- `complete`: source identity is sufficient and consistent.
- `noncritical-incomplete`: source identity is reliable; optional fields are absent.
- `critical-incomplete`: source path or filename cannot be verified.
- `conflicting`: metadata points to another raw source.

Preserve existing metadata unchanged. For ordinary packages, metadata is optional. Create missing metadata only for a verified source when explicitly included in the confirmed plan. Use a vault-relative raw path and verified values. Simulink packages follow the [shared import rules](simulink-package-v1.md).

```markdown
# Derived Metadata

- 原始文件路径:
- 原始文件名:
- 原始文件修改时间:
- derived 创建时间:
- 生成工具:
- 已知问题:
```

Use `未知` when a value cannot be established; do not invent it.

## Plan And Copy

Identify each processed tree, contents, matched raw file, matching evidence, exact derived target, certainty, conflicts, metadata status and action, and blocking reason. For Simulink packages, include schema, declared status, recomputed status, and validation issues.

For a clear batch, summarize the scope, package count and path mapping while keeping each package's source and exact target clear. List skips, conflicts and uncertain items separately. Confirm the plan once unless already confirmed and unchanged. Exclude later additions.

After confirmation, for each approved package:

1. create the exact target folder if needed;
2. copy only confirmed items without overwriting unapproved conflicts;
3. verify the copied tree;
4. create confirmed missing metadata only after verification;
5. rerun applicable package validation at the destination.

Report verified and failed copies, skips, metadata created or preserved, conflicts, uncertain matches, package status, verification strength, and next ingest candidates.
