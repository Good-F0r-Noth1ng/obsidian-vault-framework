# Textbook Ingest

Use this reference for a book or textbook chapter in the selected category (for example `raw/books/` or `derived/books/`). Treat one chapter, or one coherent subsection range with a clear learning goal, as the default logical source unit.

## 1. Scope And Reading Entry

- Use a reliable matched `derived/` package as the primary reading entry for chapter continuity, headings, prose, and searchable context.
- Keep `raw/` as the final source of truth. Return only to the relevant raw pages for formulas, signs, subscripts, figures, tables, worked-example values, edition identity, or uncertain wording.
- Record book title, author or editor, edition, volume when applicable, chapter, section range, page range, and the raw/derived mapping.
- If several chapters are requested, process them separately unless the user explicitly approves one thematic synthesis. Preserve a separate evidence map for every chapter.

## 2. Chapter Map

Before drafting, build a compact map:

```text
教材与版本：
本次章节或小节：
学习目标：
前置知识：
核心定义：
关键推导：
例题或图表：
适用条件与约定：
与现有 Wiki 页的关系：
需要 raw 局部回查的位置与原因：
```

Anchor important claims to page plus section, equation, figure, table, example, or exercise identifier when available. If the derived page marker is uncertain, record that uncertainty and verify the corresponding raw location before writing a precise citation.

## 3. Extraction Rules

Extract the chapter's reasoning chain rather than copying its prose:

1. What problem the chapter solves and why it matters.
2. Definitions, assumptions, coordinate conventions, normalization, units, and valid operating region.
3. The main derivation steps and the physical meaning of every variable.
4. Worked examples, figures, and tables that test or illustrate the argument.
5. Common mistakes, boundary cases, and links to the learner's current learning goal.
6. A minimal calculation, derivation check, simulation, or experiment that could verify the key claim.

Distinguish textbook statements, the learner-facing explanation, and pending verification. Do not turn a worked example or printed waveform into evidence that the local model or experiment has been run.

## 4. Wiki Output

Prefer one topic-centered note in the vault's learning route resolved by `source-routing-and-incremental.md` when the purpose is learning the textbook material or preserving the learner's developing understanding. Single-source status alone does not determine the route. Put this review block near the top:

```markdown
> [!summary] 回看入口
> - 核心问题：
> - 主要结论：
> - 前置知识：
> - 适用范围：
> - 常见误区：
> - 下一项最小验证：
```

Keep definitions, checked formulas and their limits in context. Do not split out concept or formula pages as evidence improves. Use relevant textbook material to support project design where needed. Follow [shared routing](source-routing-and-incremental.md#route-by-page-purpose) for independent study, project preparation and actual runs. Link existing analyses in a separately scoped synthesis.

When code is useful, include prerequisites, complete minimal code, explicit edit points, a run command, expected observations, and boundary cases. Record the environment and actual output only after execution. Label the evidence as agent-run, learner practice, or target-platform verification.

## 5. Planning Additions

Add only the relevant fields to the canonical write plan:

```text
教材、作者与版本：
章节、小节与页码范围：
章节学习目标与前置知识：
关键公式、图表、例题及 raw 回查点：
拟保留的稳定页面锚点：
回看入口内容：
最小验证任务与完成标准：
原页证据更新与后续综合候选（如有，不自动写入）：
```

## 6. Verification Additions

Verify that:

- every important formula, figure, table, parameter, and worked-example value has a resolvable source anchor;
- formula signs, subscripts, units, conventions, and applicability were checked against raw where derived was uncertain;
- the note separates textbook content, explanation, and pending verification;
- the review block states prerequisites, scope, misconceptions, and the next minimal verification;
- unrun examples and printed waveforms are not presented as local simulation or experiment results;
- checked and pending claims retain their actual evidence state without automatic page promotion;
- stable headings, block IDs, and verified conclusions were preserved during incremental updates unless evidence required a change.
