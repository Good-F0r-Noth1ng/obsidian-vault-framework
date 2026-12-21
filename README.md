# Obsidian Vault Framework

[English](README.md) · [简体中文](README.zh-CN.md)

An Obsidian starter vault for learning, research and projects. Follow a claim from a note back to its source, distinguish a proposed test from an observed result, and keep one detailed account of each finding.

## Start with one source

1. Make a separate private copy of the framework and open its root as a vault in Obsidian. Keep the public checkout free of personal content.
2. Read [AGENTS.md](AGENTS.md). Put unclassified captures in `inbox/` if useful. Preserve original files under `raw/` and verify each imported copy.
3. Read the original directly when practical. For scans or complex layouts, import a matched reading aid into `derived/` after separate preparation. Conversion is optional.
4. Choose a [template](docs/architecture.md#page-and-template-guide) and write only what the evidence supports. Link the page from the [index](wiki/index.md) or a reachable section index. Append successful changes to the [log](wiki/log.md).

The public starter excludes live content by default. The index and log are tracked exceptions. Review [publishing boundaries](docs/publishing.md) before sharing any changes. Adjust ignore rules separately in a private copy if you intend to version notes.

## Where knowledge belongs

| Wiki folder | What to keep there |
| --- | --- |
| `01-learning/` | Reusable explanations, methods, derivations and questions |
| `02-projects/` | Project decisions, preparation and evidence from actual runs, including failures |
| `03-literature/` | One evolving note per paper or patent application, with actual reading coverage |
| `04-synthesis/` | Comparisons across sources with conditions, disagreements and limits |

A project can start before a run. Record an experiment only after execution. Keep a short result in the project note or link to a detailed record. Create a synthesis only when requested. Existing vaults may retain local names and routes. See the [architecture and migration guide](docs/architecture.md) for a worked example and the previous nine-folder mapping.

## Optional Wiki browser

In a **private practice copy**, enable Obsidian's built-in **Bases** plugin and open [templates/wiki-browser.base](templates/wiki-browser.base). To try it, copy [the fictional source note](examples/tank-level-source.md) to `wiki/03-literature/` and [the learning note](examples/tank-level-learning.md) to `wiki/01-learning/`. In **Active literature** and **Learning**, each example should appear once; a design template or the original in `examples/` should not appear. Do not copy either example into a live collection unless you want it there.

The views use the starter's existing folder routes. The optional `preview` text says what the page covers or concludes; `keywords` is a separate list of useful terms. Older notes with neither field still appear with blank cells. In the literature folder, an optional checkbox `archived: true` selects **Archived literature**; archived files of type `source-note` under `archive/` also appear there. The view does not move files, assign a reading stage or grant write permission. If you use other routes, adapt the filters in your private copy. Without Bases, browse the existing [Wiki index](wiki/index.md) and use the normal workflows.

## Optional Codex skills

You can maintain the vault manually. The `skills/` folder contains distribution copies. Cloning this repository alone does not install them. Copy each selected directory intact to one of the [Codex skill locations](https://learn.chatgpt.com/docs/build-skills).

| Scope | Example destination |
| --- | --- |
| Current user | `$HOME/.agents/skills/obsidian-raw-import/` |
| One repository | `<repository>/.agents/skills/obsidian-raw-import/` |

Check for existing versions before copying. Avoid installing duplicate names in both locations. Keep the selected directories together as siblings for model validation. Run each skill's commands relative to its directory. This starter ignores local `.agents/` settings in Git.

| Core skill | Task |
| --- | --- |
| [obsidian-raw-import](skills/obsidian-raw-import/SKILL.md) | Plan original imports and verify file length and SHA-256 |
| [obsidian-derived-import](skills/obsidian-derived-import/SKILL.md) | Match existing artifacts to a source and verify the copied tree |
| [obsidian-ingest-to-wiki](skills/obsidian-ingest-to-wiki/SKILL.md) | Read by source type, confirm exact edits and check write boundaries |
| [obsidian-vault-lint](skills/obsidian-vault-lint/SKILL.md) | Audit selected pages or the vault and verify separately approved repairs |

For example, ask “Use $obsidian-ingest-to-wiki to inspect the selected paper and propose an update to its existing note. Stop before writing.” Saved web clips can be stored, but currently lack a dedicated ingest workflow.

### Optional Simulink extension

[obsidian-simulink-extract](skills/obsidian-simulink-extract/SKILL.md) guides static extraction to a staging directory outside the vault. It provides preflight, source checks and a [shared package validator](skills/obsidian-simulink-extract/references/simulink-package-v1.md). Inspecting model internals requires a MATLAB/Simulink-capable environment. A simulation requires a separately confirmed scenario. A complete package does not establish successful execution.

| Operation | Requirements |
| --- | --- |
| Core scripts and Wiki scans | PowerShell. Use PowerShell 7.5+ on Windows for the full set. Ordinary documents require neither Python nor MATLAB. |
| Declared Simulink package import, reading or scan | Sibling extension, Python 3 and PyYAML visible to `python -I -B`. Checking a package does not launch MATLAB. |
| Model source protection | PowerShell 7.5+ for the source verifier |
| Full automated tests | Windows, PowerShell 7.5+, all five skills and the package validator dependencies. Some tests also run Windows PowerShell when available. |

If validation is unavailable, hold the affected import and disclose unverified claims. A Full or Simulink scan encountering a declared package reports failure. Wiki-only scans and ordinary imports remain independent. macOS and Linux have not been verified.

For model packages, check the active Python interpreter in the same terminal.

```powershell
python -I -B -c "import yaml; print(yaml.__version__)"
```

[Isolated mode](https://docs.python.org/3/using/cmdline.html#cmdoption-I) ignores user site-packages. If the import fails, activate a dedicated virtual environment with PyYAML installed and repeat the check. Ordinary Wiki scans do not need this step.

### Read-only check

Run from the repository root in PowerShell. For a private vault, point `-VaultRoot` to its root.

```powershell
./skills/obsidian-vault-lint/scripts/scan-vault-structure.ps1 -VaultRoot . -Scope Wiki -Compact
```

Check `scan_status` and `findings` separately. A completed scan can contain defects. See [local verification](docs/publishing.md#verify-locally) for tests.

## Optional cross-project vault reference

To reuse notes while working in another project, append the block below to your agent's personal instructions. For Codex, the default file is `~/.codex/AGENTS.md`. If you set `CODEX_HOME`, use that directory. A nonempty `AGENTS.override.md` there takes precedence. See the [Codex instruction guide](https://learn.chatgpt.com/docs/agent-configuration/agents-md).

Replace `<VAULT_ROOT>` with the absolute path to your private vault **only in your local instructions**. The agent still needs permission to read that directory. No skill installation is required for this lookup.

```markdown
## Cross-project vault reference

My knowledge vault is at `<VAULT_ROOT>`.

When I ask, or when prior notes could materially help, consult the vault
read-only. Useful cases include continuing research, checking conventions,
comparing implementations and reusing test methods.

1. Read the vault's `AGENTS.md` and `wiki/index.md` first. Follow relevant
   entries only. Check original evidence as needed under the vault rules.
2. If you use a note, cite it and explain what it informed. Keep private
   paths and note content out of public deliverables.
3. Use current project files and run evidence for versions, parameters,
   implementation and observed behavior. Flag conflicts before reuse.
4. If the vault is inaccessible or has no useful material, continue with
   available evidence and explain any limits that affect the answer.
5. Get separate authorization for any vault changes and follow its rules.
```

See [how the three instruction layers work together](docs/architecture.md#cross-project-reference) for an example.

## License

The framework and the five bundled skills are source-available under the [MIT + NO CLAUDE License (MITNC-1.0)](LICENSE), identified as `LicenseRef-MITNC-1.0`. It permits commercial use by non-excluded parties; it is not the standard MIT license or a general ban on commercial use. Section 2 defines the Anthropic exclusion and distinguishes independent end users choosing tools for their own purposes.

Keep the complete license with redistributed copies, including a skill copied on its own: each distributed skill directory includes its own `LICENSE`. This change applies from the v0.3.0 release line. Earlier versions made available under MIT (including v0.2.0 and the later pre-change commits) retain their original terms. Third-party tools and dependencies retain their own licenses. Your sources and notes do not automatically take on the framework license. See the [upstream license text](https://github.com/the-shop/mitnc/blob/c60939f/LICENSE).
