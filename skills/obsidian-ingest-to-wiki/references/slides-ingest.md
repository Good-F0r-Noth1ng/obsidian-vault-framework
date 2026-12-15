# Slides Ingest

Use this reference for instructional and technical slides, including decks kept with a project.

Slides ingest should produce reusable learning structure, concept relationships, diagram explanations, example routes, and research questions. Do not treat slides as papers, documentation, or simulation models.

## Contents

1. Scope and preferred input
2. Passport additions and reading focus
3. Extraction and claim rules
4. Relation to other source types
5. Wiki output and page skeleton
6. Planning additions
7. Verification additions

## 1. Scope

Applicable sources:

- course slides
- seminar or group-meeting slides
- technical exchange PPTs
- learning-route slide decks
- method introduction slide decks
- derived slide packages from PPT, PPTX, PDF, MinerU, or similar extraction tools

Classify by purpose. Use the folder and project context to identify the source, and the extension to select a reader.

## 2. Preferred Input

Use a reliable matched derived package in its existing location when available. Follow the [shared package reading and source checks](source-routing-and-incremental.md#reading-documentation-and-slide-packages).

## 3. Type-Specific Passport Additions

Record slide-specific details alongside the [source identity and inspected scope](source-routing-and-incremental.md#resolve-sources):

```text
提取工具：
原始格式：
主要主题：
关联模型、论文或说明文档：
课件支持的学习问题或资料用途：
```

## 4. Reading Focus

Trace slide order, diagrams, captions, examples and figure-to-text associations. Consult speaker notes when present and relevant. Check the original slide when the extracted order or visual relation affects the interpretation.

## 5. Extraction Focus

Extract:

- slide purpose and intended audience
- overall knowledge structure
- learning sequence
- core concepts and repeated terminology
- concept relationships and prerequisite chains
- key diagrams, topology figures, control block diagrams, flowcharts, and comparison tables
- examples, exercises, or case-study routes
- formulas and symbols when clearly defined
- links to related papers, documentation, simulation models, or existing wiki pages
- confusing points, possible misconceptions, and terms requiring explanation or convention checks in the learning note
- user-relevant research questions and follow-up reading tasks

## 6. Claim Rules

Use cautious wording:

- Use `来源内容` for direct slide claims.
- Use `我的理解` for an inferred learning route, concept hierarchy, or engineering connection.
- Use `证据支持` when an identified slide diagram or table supports a specific interpretation within the slide's evidence boundary.
- Use `待验证：需要文献核查` when a slide makes a technical or performance claim without adequate citation.
- Use `待验证：需要模型或说明文档核查` when a slide refers to a simulation model, operating procedure, or parameter setting.

Stop rules:

- Do not treat slide claims as peer-reviewed literature conclusions.
- Do not generalize performance, experimental, or simulation claims from slides alone.
- Keep formulas in the relevant note; call them checked only after symbols, assumptions and source context are verified.
- Do not replace a source-grounded figure with an invented diagram unless it is clearly marked as an interpretation diagram.
- If a slide diagram lacks source or context, use it as a learning aid and mark the evidence boundary.

## 7. Relation To Other Ingest References

Use slides as learning and routing material.

When a slide deck points to a paper, use `paper-ingest.md` standards before writing literature conclusions.

When a slide deck explains how to run or configure a model, use `documentation-ingest.md` or `simulation-model-ingest.md` before writing operation or behavior claims.

When a slide deck contains a control block diagram, topology diagram, or concept map, it may support a topic or project note, but the wiki note must state that the figure is slide-derived.

When a slide deck introduces a formula, record it as a formula clue unless the formula is fully defined and source-grounded.

## 8. Wiki Output

Follow [shared routing](source-routing-and-incremental.md#route-by-page-purpose). Preserve the reasoning, diagrams, examples and learner questions in a coherent topic note. For project work, use relevant slides to explain the design in context without requiring a separate page.

Keep local concepts, checked formulas, prerequisites and ordinary questions in that note. Link existing relevant notes without automatic backlink edits. Do not create a source-centered writing page or split a deck into concept, formula, question and research-direction pages just to follow a template.

Evaluate actual execution under project and run evidence rules. A project-local comparison can remain in context. Independent synthesis requires explicit scope and its own exact plan. Resolve material route or source conflicts before writing.

## 9. Wiki Page Skeleton

For a coherent slide-based learning note, adapt only useful sections:

```markdown
# <source-name>资料整理

## 资料护照

## 课件用途

## 知识结构

## 学习路线

## 核心概念

## 关键图示与框图

## 例题或对比关系

## 与已有知识页的关系

## 待核对与后续学习

## 暂不能写的结论

## 待验证问题

## 来源锚点
```

Apply `wiki-page-standards.md` to the selected note and mark slide-derived evidence clearly; optional candidates do not authorize additional content pages.

## 10. Planning Additions

Use [wiki-write-contract.md](wiki-write-contract.md) for the user-facing plan. Check the following items where applicable. Show additional details only when they affect the proposed content, evidence limits, scope or user decision. Keep all applicable analysis and verification steps.

```text
相关现有笔记与必要的计划内修改：
使用的 derived 文件：
课件来源结论：
需要文献核查的结论：
需要模型或说明文档核查的结论：
```

## 11. Verification Additions

In addition to `references/wiki-write-contract.md`, verify:

- Important claims have slide/page/image anchors.
- Slide-derived evidence is marked as slide-derived where needed.
- Literature, model, or operation claims are not overstated from slides alone.
- Related existing notes are linked with a purpose; backlink edits occur only in the confirmed plan.
