# Simulink processed package v1

This is the shared contract for extraction, import, lint and ingest. Validate read-only with PowerShell and the installed Python 3 + PyYAML (`python -I -B`). Resolve the script relative to this skill. If the script or runtime is unavailable, report that validation did not complete. Do not substitute a second parser.

```powershell
& "<extract-skill>/scripts/validate-simulink-package.ps1" -PackagePath <package> -VaultRoot <vault>
```

## Declarations

Use UTF-8 YAML frontmatter in `metadata.md`. Prefer block lists/maps for new packages. Existing inline lists/maps are supported. Duplicate keys, aliases and unreadable syntax require review. Do not rewrite existing packages during validation.

```yaml
---
artifact_type: simulink-model
schema_version: obsidian-simulink-package/v1
generated_by: obsidian-simulink-extract
package_status: complete
source_path: raw/models/example.slx
source_file: example.slx
processing_depth:
  - model-overview
screenshots_requested: []
simulation_requested: false
simulation_executed: false
simulation_status: not-requested
required_files:
  - metadata.md
  - model_overview.md
  - full.md
  - dependencies.md
  - checks.md
conditional_artifacts:
  model_structure.json: structure-export
artifact_status:
  model_structure.json: generated
missing_files: []
known_issues: []
---
```

All keys above except `generated_by` are required in v1. Include the generator and all five core files in new extractor output. Check every declared path relative to its own package. Verify the source file under the vault's `raw/` and its basename. Use only the [four simulation tuples](simulation-workflow.md). An executed run needs its own report and supporting evidence. Package integrity alone cannot establish execution or model behavior.

## Artifacts and reasons

Required files must exist and be nonempty. Conditions and statuses must have identical path keys. A generated file must be nonempty, a generated directory must contain a file. A skipped artifact must be absent. A failed artifact may be partial. List only missing required/generated artifacts in `missing_files`.

For new packages record each skip/failure in `checks.md` using the exact relative path, status and reason on one row.

| Artifact | Status | Reason |
| --- | --- | --- |
| code_analysis.md | skipped | 未发现直接引用的外部 MATLAB 文件 |

Accept existing English/Chinese explanations tied to that artifact in `checks.md`, `known_issues` or the metadata body. Legacy screenshot evidence may also use a declared generated `dependency_facts.json` screenshot record with matching PNG path, status and nonempty reason. Flag ambiguous evidence for review without declaring a missing artifact.

## Decision order

1. Invalid fields, source identity, paths, declarations or simulation tuple → `contract-mismatch`.
2. Missing required/generated output or nonempty `missing_files` → `incomplete`.
3. Failed conditional output → `degraded`.
4. Otherwise → `complete`.

Calculate `ContentStatus` first. A different valid `DeclaredStatus` makes `ComputedStatus` a contract mismatch. Missing status receives one field diagnosis. Unknown schema or parse failure leaves content and computed status unset. Review `PendingVerification` independently of structural status. Unresolved checks pause import. Check `BlockImport` and `RequiresExplicitConfirmation`, not process exit alone.
