# Wiki Page Standards

Shared standards for page roles, evidence, formatting, properties and meaningful links. Actual directories come from the current vault rules through `source-routing-and-incremental.md`.

## 1. Page Roles And Evidence

| Role | Main purpose | Minimum useful content |
| --- | --- | --- |
| 学习笔记 | understanding, derivation, implementation preparation | learning question, conventions, reasoning, sources and open checks |
| 项目笔记 | design, develop or reproduce a specific system | goal, available design or implementation, key decisions and sources, verification status and open work |
| 实验记录 | a documented execution, including failure | object and version, conditions, environment, recorded results or diagnostics, bounded conclusions |
| 文献笔记 | understand and analyze one paper or patent | source identity, actual reading coverage, problem, technical approach, evidence, limits and local questions |
| 综合页 | reason across evidence about a defined question | included sources, comparable conditions, evidence differences, qualified judgment and next check |
| 索引入口页 | navigation | explain coverage and why the linked pages belong |

Page role is independent of reading progress and evidence strength. Do not classify every note as an early or mature concept page. Record the actual evidence status of important claims where it matters: source-reported, formula checked, independently derived, actual run observed, or still uncertain. One page may contain both checked and unchecked claims.

Strong evidence may come from independent sources or an adequate derivation, reproducible run, experiment, or authoritative document. Do not count repeated citations of the same result as independent support. Becoming better supported does not require a new page, a move, or a global status change. Do not normalize legacy properties or unrelated pages.

## 2. Adaptable Structures

Use only sections needed by the task; do not create empty headings or force a separate template directory.

- Learning: question and recall entry; prerequisites; intuition and derivation; engineering meaning; source anchors; next verification.
- Project notes and run records follow [project-ingest.md](project-ingest.md). Record a small verified result in context or link to independently maintained details. A project can exist before execution.
- Literature: source identity and reading coverage; technical approach, evidence, interpretation and local questions. Apply `paper-ingest.md` for papers or `patent-ingest.md` for patents.
- Synthesis: question and scope; sources and evidence; aligned comparison; agreements and conflicts; judgment or hypothesis; validation path. Apply `synthesis-ingest.md`.
- Index: scope, useful entries with brief purposes, and only genuinely relevant next navigation.

Prefer updating a coherent existing note. Keep the detailed analysis, local comparisons and questions for each paper or patent application in its main note. Create synthesis only under an explicitly requested and confirmed synthesis scope.

## 3. Evidence Labels

Use the smallest relevant subset:

- `来源内容`: directly stated or observable in an inspected source.
- `证据支持`: a bounded conclusion supported by identified evidence.
- `我的理解`: learner-facing explanation or interpretation.
- `审稿判断`: evaluation of contributions, assumptions, evidence or risks.
- `待验证`: a claim or hypothesis still requiring a defined check.

Keep author reports, independent derivation, hypotheses, agent-run checks and target-hardware evidence distinguishable. Reading coverage, user-attested mastery and actual validation are different facts. Do not describe an agent reading as proof of user mastery.

## 4. Evidence Boundaries

- Paraphrase with page, section, formula, figure, table, block or image anchors rather than copying source passages into Wiki.
- Do not invent bibliography, figures, formulas, parameters, data or run results.
- Use reliable derived content as the main reading layer; verify raw identity and precision-sensitive content locally.
- Existing Wiki notes are working inputs, not independent verification. Preserve the chain to inspected original sources or actual run evidence.
- Textbook results, author plots, static structures, expected output and unrun code do not establish a completed local run.
- Define symbols, axes, signs, normalization, units, assumptions and applicability when needed for formulas.
- When a needed figure or table is unavailable, record `建议后续提取`; do not generate or guess it in ingest.
- State which claim each actual figure or table supports. Do not generalize beyond source conditions.
- Distinguish missing evidence, conflicting evidence and uncertainty in interpretation.

## 5. Links And Embeds

Use Obsidian links such as `[[页面名]]`, `[[页面名|说明]]` and `[[页面名#标题]]` for existing internal targets. Use Markdown links for external URLs. Use `![[vault-relative-path]]` for local embeds only after verifying that the target exists and supports the nearby explanation.

Links explain the relation: source, prerequisite, comparison, support, contradiction, preparation or actual result. Do not create empty target pages or low-value links to increase connectivity. Check exact titles and aliases before creating a synonym duplicate.

If a related page is already in the confirmed write plan, add a useful backlink when appropriate. Otherwise link it without changing it; a backlink is not authority to expand a default individual literature task. Do not require both endpoints to change for every link.

## 6. Math And Visual Explanations

Use LaTeX for mathematical expressions and explain the necessary conventions. Use a compact recall block when it improves later review. Use callouts sparingly for material uncertainty, a concrete question, implementation notes or examples.

Use Mermaid only when it clarifies a real relation or flow. Mark an original explanatory diagram as `理解图`; do not substitute it for source evidence. Embed representative figures, not decorative images or every source page.

## 7. Properties

Follow the vault language and existing property names. Choose only useful fields such as `type`, `topic` and `source_path`. Preserve the native keys `tags` and `aliases`. Chinese equivalents include `类型`, `主题`, `来源`, and a literature identifier when retrieval needs it. Store full author, title, year, DOI or source URL in the literature note; do not require duplicate bibliography in YAML. For projects, prefer `类型: 项目笔记` or `类型: 实验记录` and a shared `项目` identifier when useful. Keep material version details with their evidence. No project dashboard, completion percentage or mastery score is required.

Reading progress may be recorded in the note or an optional specific field such as `阅读阶段`. Keep research-question progress separate from evidence support. Avoid a generic mandatory `状态`, a single confidence score for every claim, automatic timestamps without maintenance, or a `目录` field duplicating the path. Do not add empty properties or rewrite existing notes just to fit a schema.

## 8. Completion Review

Check page purpose, original-source traceability, evidence distinctions, scope, internal links, embeds and index reachability. Keep local questions useful and actionable without requiring an experiment on every page. Inspect changed pages only; page role or evidence updates do not justify unrelated migrations.
