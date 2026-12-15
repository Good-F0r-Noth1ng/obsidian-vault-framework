# Simulink package inspection

For Full or Simulink scope the scanner calls the [shared v1 validator](../../obsidian-simulink-extract/references/simulink-package-v1.md) in a batch. Wiki-only scans do not require it. Validate declared packages only. A model overview and checks without metadata are a candidate for review.

- Report source conflicts first, then missing artifacts, then declaration problems. Group related rule IDs by root cause. A missing `package_status` is one field problem.
- Distinguish declared, content and computed status. Check pending findings even when statuses agree. An unrecognized reason, unreadable frontmatter or unknown schema needs verification. Never count these as confirmed missing files.
- If the shared validator is unavailable, report scan failure. Preserve unknown results and avoid guessed defaults.

Inspect run evidence separately for behavioral claims. Route any source or package repair to an independently authorized workflow. Lint leaves models and packages unchanged.
