# Publishing a framework update

Publish only reusable scaffolding, original rules, templates, reviewed code and fictional examples. Maintain a separate working vault. Never synchronize a live vault directory into this checkout.

## Select the files

- Start from a reviewed list of exact paths. Check changes to both readmes, governance, navigation, templates, skill descriptions, references, scripts and fixtures together.
- Remove real titles, account names, absolute paths, workspace state, manifests, tokens and project details. Check Markdown links, frontmatter, comments, test data and generated examples. Preserve useful Unicode tests with fictional values.
- Exclude source documents, OCR, extracted figures, collected data, actual notes, personal indexes and maintenance history. Verify authorship and redistribution rights for each addition. Refer to [LICENSE](../LICENSE).
- Keep `wiki/index.md` generic and `wiki/log.md` as a blank starter. Both are tracked. Ignore rules cannot protect changes to tracked files. Even an ignored directory can leak a name through a new `.gitkeep`.

## Snapshot privacy

Use a new private manifest path outside the vault for each snapshot. Manifests may contain absolute paths, file hashes, allowed filenames and the prior log in Base64. Anyone with the manifest can decode that log. Keep it out of public commits, issues, pull requests, CI artifacts and releases. Follow your local retention policy after verification.

## Verify locally

From the repository root, inspect tracked, untracked and staged paths separately.

```powershell
git status --short --untracked-files=all
git ls-files
git diff --check
git diff
git diff --cached
git check-ignore raw/papers/example.pdf derived/books/example/full.md wiki/01-learning/private.md .codex-work/run.json .obsidian/app.json .env
```

Inspect new files directly. A clean diff alone omits untracked additions. Check that all intended placeholders remain visible to Git. Avoid blanket staging.

Run the five test scripts on fictional data with the dependencies described in the [README](../README.md). The tests create and clean up temporary fixtures. Use a disposable test location.

```powershell
Get-ChildItem skills/obsidian-*/scripts/test-*.ps1 | ForEach-Object {
    pwsh -NoProfile -File $_.FullName
    if ($LASTEXITCODE -ne 0) { throw "Test failed in $($_.Name)" }
}
```

Check copy verification with matching and mismatched samples. Try Wiki scans with and without the optional extension. Inspect scan completion and findings separately. Verify that a missing model validator fails visibly for declared packages. Do not load real models or run simulations as part of these tests.

Review the final file list and any limits on validation before a separately authorized commit or publication.
