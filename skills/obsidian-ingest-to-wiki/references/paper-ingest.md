# Paper Ingest

Use this reference only for sources classified as paper, thesis, dissertation, review, or method literature in the current vault, for example under `raw/papers/` or `derived/papers/`.

This file defines the paper reading branch from `SKILL.md`.

## Contents

1. Derived package reading
2. Reading coverage declaration
3. Three-pass paper reading
4. Lightweight terminology ledger
5. Evidence reconstruction and reviewer diagnosis
6. Claim-evidence diagnostic matrix
7. Claim strength and alternative explanations
8. Wiki output
9. In-note formula verification
10. Planning additions
11. Verification additions

## Paper Derived Package Reading

Follow the global `raw/derived/wiki` rules in `SKILL.md`.

When a reliable package exists (for example `derived/papers/<source-file>/`), read it in this order:

1. `metadata.md`
   When present, use it to confirm source identity, corresponding raw path, extraction method, generation notes, split/merge status, and known issues. When missing, use the [source matching rules](source-routing-and-incremental.md#resolve-sources) and record any anchor limitations.
2. `full.md`
   Use it as the primary reading text for speed read, broad read, and full close reading. In the current vault, MinerU-derived paper packages normally use `full.md` as the main readable artifact.
3. `layout.json` or `block_list.json`
   Use them to support page, paragraph, figure, table, equation, and block anchors when available. If unavailable, use headings in `full.md` and the raw PDF for location checks.
4. `images/`
   Inspect same-source images when they clarify a technical explanation or support a specific claim. Do not embed decorative images.
5. raw PDF
   Use the raw PDF to verify formulas, figures, page numbers, DOI, bibliography, and OCR-uncertain text. If derived content conflicts with the raw PDF, treat the raw PDF as the final source.

If no reliable derived package exists but the raw PDF is text-searchable, direct raw ingest is allowed under the global rules.

If the raw PDF is scanned, image-based, formula-heavy, or layout-sensitive, ask whether the user wants to generate `derived/` first. Do not automatically OCR, convert, or create derived files.

If a future reading package comes from a reading tool and contains `paper.md`, `source_map.json`, `translation_notes.md`, or `assets/`, use those files according to that tool's source map. Do not assume ordinary MinerU-derived packages contain them.

## Reading Coverage Declaration

Before drawing paper-level conclusions, declare the actual reading coverage:

```text
目标阅读层级：速读 / 泛读 / 泛读＋重点精读 / 完整精读
实际完成层级：
主要读取层：derived / raw / reading package
机器实际读取范围：
用户声明已读范围：
正文覆盖：
附录覆盖：
补充材料覆盖：
未覆盖内容：
未覆盖原因：
raw 回查范围：
可用锚点类型：页码 / 章节 / 段落或 block / 公式 / 图 / 表 / claim ID
覆盖结论：完整 / 部分完整 / 无法确认
未覆盖内容对结论的影响：
```

Keep machine-read coverage separate from user-attested reading. User-attested reading does not substitute for material inspected in the current workflow. Do not claim full-paper coverage when missing appendices, supplementary material, unreadable pages, or unavailable assets may affect the main conclusion.

Use a compact `阅读与证据范围` block in the main paper note. The declaration must describe what was actually inspected; it must not mechanically repeat the requested reading level.

## Paper Reading Branch

Use the passes below according to the requested scope and the relevance found in the paper.

First classify the paper:

- Review paper: research status, hotspots, new methods, unresolved problems, directions worth exploring.
- Research paper: research problem, method, experiment/simulation, results, conclusion, limitations.
- Method paper: model, algorithm, formulas, parameters, applicable conditions, reproducibility path.

Speed read:

- Title: research problem and method.
- Abstract: objective, method, main results, conclusion.
- Conclusion: core author claims.
- Keywords: relevance to the user's direction.

Use inspected evidence to decide whether broad reading serves the goal. If screening is the endpoint, give the relevance judgment and its reason. Otherwise continue within this task.

Broad read:

- Introduction: why the work is done.
- Method: how the work is done.
- Results: what was obtained.
- Discussion: limitations and future work.

Identify the main argument, methods, evidence and decisive figures. Unless the user specified the endpoint, use these findings to choose the next step:

- When the paper provides background and the overview answers the current need, finish at broad reading and explain its use.
- When the useful evidence is concentrated in a method, equation, operating condition or experiment, closely read those parts and trace the assumptions, baselines and results needed to interpret them. Record the actual sections and anchors as `泛读＋重点精读`.
- When the central contribution bears directly on the goal and its assessment depends on the chain from assumptions through methods to results and limitations, proceed to full close reading.

Full close reading:

- Cover the full paper, including introduction, related work, method, results, discussion, conclusion, appendices, and key supplementary material.
- Treat methods, results, figures, formulas, terminology, limitations, preconditions, and relevance to the user's research as high-priority evidence zones.
- Check whether the method is reproducible, whether results support conclusions, whether figures are over-interpreted, whether formula symbols are consistent, and whether limitations affect transfer to the user's research.

Apply the output depth according to the completed reading stage:

- Speed read: output only relevance, whether to continue, and the reason.
- Broad read: output a condensed evidence reconstruction of the paper's main line.
- Focused close reading: report the scoped judgment, its original evidence and conditions, and which conclusions remain outside that coverage.
- Full close reading: output the complete evidence reconstruction, claim-evidence diagnostic matrix, reviewer diagnosis, and applicable claim-strength and alternative-explanation checks defined below.
- If speed reading determines that the paper should not enter broad reading, stop the paper-level reading workflow. This is a whole-paper relevance decision, not permission to omit selected sections from a full close reading.

Do not produce a chapter-by-chapter retelling or merely rewrite the abstract and conclusion. Use concise evidence reconstruction only where needed to establish the problem, method, claimed contribution, conclusion, evidence chain, and applicability boundary. Then perform a separate reviewer-oriented diagnosis.

Use the canonical labels `来源内容`, `证据支持`, `审稿判断`, and `待验证`.

## Lightweight Terminology Ledger

Build a lightweight terminology ledger during broad or full reading. During speed reading, add an entry only when terminology ambiguity affects the relevance decision.

Include only terms that are central to the method or contribution, repeatedly abbreviated or symbolized, ambiguous in translation, internally inconsistent, or likely to conflict with an existing Wiki term or alias. Do not turn ordinary vocabulary into ledger entries.

| T-ID | 原文术语 | 首选术语 | 变体、缩写或符号 | 来源定义与锚点 | 适用范围或歧义 | Wiki 处理 |
|---|---|---|---|---|---|---|
| T01 |  |  |  |  |  |  |

Use one of these Wiki decisions:

- `保留原文`
- `采用规范译名`
- `映射到现有页面或 alias`
- `留在主笔记待核对`
- `待确认`

Separate the paper's source definition from the reader's working interpretation. A ledger entry does not authorize a new content page or an alias edit in another note. Keep the ledger as a reading aid by default; include a compact table in the main paper note only when it prevents material ambiguity or supports stable Wiki naming.

## Evidence Reconstruction And Reviewer Diagnosis

After a full close reading, output both layers below. Do not choose only one.

### A. 论文证据性重构

Use the structure `问题 -> 方法 -> 贡献 -> 结论与证据 -> 条件与边界`.

1. 作者定义的问题和真实技术瓶颈分别是什么？
2. 方法通过什么机制解决该问题？
3. 作者声称的贡献是什么，相对于已有工作新增了什么？
4. 作者得出了哪些核心结论？哪些公式、图表、仿真或实验支持这些结论？
5. 结论在什么假设、对象结构、参数和工况下成立？作者明确承认了哪些局限？

For every important item, provide a page, section, equation, figure, table, paragraph, or claim anchor.

### Claim-Evidence Diagnostic Matrix

After Layer A, assign stable IDs to claims that affect the contribution, main conclusion, method validity, comparative advantage, or transferability. Do not create a row for every sentence.

| Claim ID | 作者主张 | 来源锚点 | 证据类型与锚点 | 论证机制或 warrant | 前提与限定条件 | 证据缺口 | 支持状态 |
|---|---|---|---|---|---|---|---|
| C01 |  |  |  |  |  |  |  |

Use the following support states or their equivalents in the vault language.

- `充分支持`
- `部分支持`
- `仅相关`
- `未直接支持`
- `与证据冲突`
- `无法核验`

Keep `作者主张`, `证据支持`, `审稿判断`, and `待验证` distinct. The warrant may be author-stated or reviewer-inferred; mark reviewer inference explicitly. For broad reading, include only claims decisive to the paper's main line. For full close reading, cover every core claim that affects the main contribution, conclusion, or applicability boundary.

### B. 审稿人诊断

Base every diagnosis on Layer A. Do not present reviewer inference as a paper fact.

1. 论文实际解决了什么，解决到什么程度？
2. 作者声称的贡献中，哪些得到充分证明，哪些可能表述过强？
3. 最可能受到 reviewer 质疑的地方在哪里？
4. 哪些内容可以迁移到用户当前研究？迁移前需要补充什么理论、仿真或实验验证？
5. 围绕当前问题，哪些部分值得精读、泛读、略读或后续回看？

For reviewer risks:

- Identify innovation, assumption, baseline, ablation, evidence, reproducibility, failure-condition, and overclaim risks when relevant.
- Prioritize risks only when multiple material risks exist.
- Use `高风险 / 中风险 / 低风险` according to their effect on the main contribution or conclusion.
- Do not invent risks or force every paper into all three levels.

#### Claim Strength And Alternative Explanation Check

Apply this check to contribution, superiority, causal, generalization, and transferability claims when their wording may exceed the direct evidence.

Use these strength categories:

1. `描述或观察`
2. `相关或关联`
3. `预测`
4. `干预性影响或性能改善`
5. `因果结论`
6. `证明或普适性结论`

Never strengthen the paper's wording during Wiki synthesis. If the evidence permits a weaker statement than the author's wording, retain the author claim under `来源内容` and state the evidence-bounded version under `审稿判断`.

| Claim ID | 作者表述强度 | 证据允许的最高强度 | 可能的替代解释 | 所需区分性验证 | 适用边界 | 建议 Wiki 表述 |
|---|---|---|---|---|---|---|
| C01 |  |  |  |  |  |  |

Check relevant alternatives without forcing every item onto every paper:

- simulation results presented as experimental or physical validation
- unequal parameters, controller bandwidth, tuning effort, sampling, PWM, solver, saturation limits, or computational budgets
- additional sensors, state information, prior knowledge, or implementation resources unavailable to the baseline
- inconsistent metric definitions, filters, statistical windows, datasets, or operating conditions
- missing ablations that prevent attribution to the claimed component
- conclusions supported only by one parameter set, speed, load, idealized model, or selected successful case
- measurement error, model mismatch, uncontrolled confounders, or selective reporting
- superiority over one baseline generalized to an entire method class

Treat alternative explanations as `审稿判断`, not as facts acknowledged by the paper. Connect each material alternative to the relevant Claim ID and state the additional theory, simulation, experiment, or ablation needed to distinguish it.

Reading priority controls attention and verification depth. It does not authorize omission from a full close reading. Never mark core method assumptions, key equations and symbol definitions, baseline definitions, simulation or experiment settings, primary result figures and tables, limitations, or failure conditions as skippable when they affect the main conclusion.

### Review-Paper Additions

For a review paper, adapt both layers above and additionally check:

- whether the literature search scope and time boundary are transparent
- whether inclusion and exclusion criteria are explicit
- whether the classification framework is internally consistent
- whether selective citation, missing counterexamples, or major omissions are visible
- whether claimed research hotspots are supported by the reviewed literature
- whether new methods and unresolved problems are clearly distinguished
- whether the review's own contribution is coverage, taxonomy, comparison method, or research agenda

## Paper Wiki Output

Resolve the literature destination through the [shared routing rules](source-routing-and-incremental.md#route-by-page-purpose). Create or update one main content note per paper. Reuse the existing note as coverage progresses, stating the actual completed range instead of duplicating notes by stage.

Keep source identity, evidence reconstruction, core claims, formulas, figure/table evidence, author setup and results, reviewer diagnosis, limitations, local comparisons and questions in that main note. One content page does not reduce the reading depth or authorize omission of core evidence.

Do not require figures for a speed read. At broad reading, select figures that help a reader revisit the main argument. At focused or full close reading, actively identify key structures, power and signal paths, control diagrams, algorithm flows, and result figures within the inspected scope. Prefer an inline embed when a verified figure materially helps the reader understand a mechanism or assess evidence. There is no figure quota; skip decorative and duplicate figures, and place a shared figure once near its best use.

For each key figure, decide whether to reuse, crop from the raw PDF, link to the original page, or defer. Compare a proposed embed with the source figure and panel. Reuse it if the relevant structure, arrows, labels, units, axes, legends, and panel relationships are complete and legible. Propose a precise crop if an omission or obvious truncation impairs technical reading and the raw PDF can materially improve it; do not recrop for cosmetic consistency. Do not infer or add missing source markings. Identify each embedded figure or panel and explain what it clarifies or supports. Provide an exact PDF page link near the figure or figure group. Related panels from the same page may share one clearly associated source link.

Judge embed suitability, source and content verification, and the strength of the claim separately. A complete image does not strengthen weak evidence. If the original figure has been verified but a usable embed is unavailable, plan an exact source-page link and retain the supported conclusion. If source evidence is missing, unreadable, conflicting, or insufficient for the claim, qualify the claim or mark the affected point as unverified.

Retain author citation context when needed to understand the paper. Mark a local comparison by the sources and passages actually inspected; do not imply that a cited paper was read when it was not. Link existing learning, literature, synthesis or run notes when useful without modifying them by default.

Do not automatically create or update synthesis, concept, formula, question or experiment pages. Propose only useful later synthesis candidates in the response. A subsequent explicit synthesis uses `synthesis-ingest.md`, its own source checks and exact confirmation; an explicitly confirmed combined task may execute together. Index, log and necessary individually confirmed attachments retain the shared write contract.

## In-Note Formula Verification

Keep formulas in the main paper note. Before calling a formula checked, establish its original anchor, symbol definitions, physical meanings, coordinate/sign/normalization conventions where relevant, assumptions, and whether it is author-derived, cited, simplified or reader-inferred. Resolve precision-sensitive OCR uncertainty against raw PDF.

If evidence is missing, retain a clearly bounded `公式线索` or `待验证` in the main note. Stronger verification updates that note; it does not create a separate formula page. An independently requested learning derivation or synthesis needs its own exact plan under the appropriate vault role.

## Planning Additions

In the [Wiki write plan](wiki-write-contract.md), report the completed depth and coverage, the source-anchored findings that shape the note, and any remaining source limitation that qualifies them. Keep the detailed evidence matrix in the note unless the user asks to review the analysis before writing. Include terms and formulas when verification changes the proposed wording or scope. For figures, list planned embeds or crops and any unresolved figure limitations that affect delivery or evidence. Do not maintain a figure ledger for the full paper.

## Verification Additions

In addition to `references/wiki-write-contract.md`, verify:

- source anchors still resolve to the same raw or derived files
- DOI, formula, figure, table, and page anchors remain consistent
- the chosen depth follows the user's scope or the relevance of the inspected content
- focused close reading identifies the sections and anchors checked and limits conclusions to that scope
- a full close reading contains Layer A, the core Claim-Evidence matrix, Layer B, and applicable claim-strength and alternative-explanation checks
- a speed-read stop does not contain whole-paper conclusions
- the reading coverage declaration matches the material actually inspected
- user-attested reading is not presented as machine-read coverage
- missing appendices, supplementary material, unreadable pages, or unavailable assets are disclosed when they may affect conclusions
- terminology-ledger entries have stable IDs, source anchors, and unambiguous Wiki handling decisions
- terminology entries separate source definitions from working interpretations
- terminology and synthesis candidates do not automatically create or modify other content pages
- the default paper task updates one main content note; any additional content output belongs to an explicitly confirmed combined task
- incremental reading preserves the existing main note and unaffected anchors
- the note distinguishes `来源内容`, `证据支持`, `审稿判断`, and `待验证`
- every core Claim ID is unique and resolves to an author-claim anchor
- every evidence anchor used by the Claim-Evidence matrix resolves to the inspected source
- support status uses only the allowed categorical labels
- every major reviewer judgment points to evidence or is explicitly marked as inference
- claimed contributions are separated from contributions actually supported by evidence
- core conclusions are paired with supporting formulas, figures, tables, simulations, or experiments
- Wiki wording is not stronger than the evidence permits
- alternative explanations are marked as reviewer judgment and connected to the relevant Claim ID
- simulation evidence is not presented as experimental validation
- comparative claims disclose material baseline, parameter, bandwidth, tuning, sampling, PWM, solver, saturation, metric, and operating-condition differences
- applicability conditions and conclusion boundaries are explicit
- reading-priority advice does not contradict the full-close-reading coverage requirement
- risk levels are used only when supported and are not mechanically forced
