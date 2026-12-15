# Simulink import decision

The local PowerShell entry forwards to the [extractor's v1 validator](../../obsidian-simulink-extract/references/simulink-package-v1.md). Run it with the vault root on the incoming package and again at the destination. Preserve existing metadata.

- If validation fails to run, identity is uncertain, or `BlockImport` is true, pause this item. Distinguish pending evidence, missing files and invalid declarations in the report.
- Include a `degraded` package only when the confirmed plan explicitly names the failed artifacts and accepts the limitations.
- A verified `complete` result permits normal import planning. Neither status authorizes copying, simulation or repair by itself.

Report declared, content and computed statuses plus findings. Keep copy fidelity checks separate from package validation.
