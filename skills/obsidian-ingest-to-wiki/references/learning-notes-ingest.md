# Learning Notes Ingest

Use this reference for a coherent learning unit of screenshots, lecture captures, handwritten notes or related images, including those kept inside a project. Interpret a standalone schematic, model screenshot or waveform according to the claim it supports.

## Contents

1. Learning-unit boundary
2. Preferred input and passport additions
3. Image mapping, evidence classes, and note output
4. Evidence updates and page scope
5. Planning additions
6. Verification additions

## 1. Unit Boundary

Treat multiple images as one source only when they form one coherent learning unit, such as:

- one course and a contiguous chapter range
- one lecture or tutorial session
- one topic captured across sequential screenshots
- one user-approved note target

For independent units from different courses, authors or platforms, follow the selection gate below. Do not infer a batch from a folder.

### Source Selection Gate

1. Group images by course, author, platform, chapter range, and topic.
2. Decide whether each group is one logical learning unit.
3. If only one unit is clear, continue with read-only inspection.
4. If several independent units remain and the requested scope does not select them, list the relevant paths and a recommended order, then ask which unit to process first.
5. For an explicit batch, scoped project or synthesis, proceed within that scope without repeating source selection. Keep the identity and evidence map of each unit separate.

The same course mirrored across platforms may remain one unit when the source relationship is clear. Different authors explaining the same topic remain separate sources unless the user explicitly approves a multi-source synthesis.

Source selection confirmation does not authorize wiki writes. Present the write plan separately and wait for write confirmation unless the exact unchanged plan has already been confirmed and execution has not introduced any material change.

## 2. Preferred Input

When a reliable matched package exists in `derived/`, use it as the primary reading entry and retain the raw images as the final traceable source. Otherwise use clear images directly from their original `raw/` locations. Do not create OCR, extracted text, crops, or `derived/` artifacts in this workflow. If conversion is needed, stop and ask whether to run a separate derived workflow; rebuild the passport and baseline afterward.

Preserve `raw/` and `derived/` unchanged. Record image-level source anchors using stable vault-relative paths and, when useful, an ordered screenshot number or visible chapter/time marker.

## 3. Type-Specific Passport Additions

Use the source identity, inspected-range and evidence baseline required by `wiki-write-contract.md`. Add these learning-unit-specific fields:

```text
学习单元：
课程或作者：
章节或时间范围：
图片数量：
排序依据：文件名 / 时间 / 章节 / 人工顺序
相关现有学习或研究页面：
需要核对的来源或公式：
```

## 4. Read And Map Before Synthesis

1. Enumerate the complete image set and establish ordering.
2. Inspect every image at least once; do not infer coverage from filenames alone.
3. Build an image-to-topic map before drafting prose.
4. Select only images that support a specific explanation for embedding.
5. Keep a complete source mapping even when only a subset is embedded.
6. Use the screenshot sequence to identify the learner's focus, current questions, and visible claims. Within the approved source scope, use textbooks, course material, papers, or official documentation to restore missing continuity and verify important formulas or claims.
7. Record each supporting source separately; do not let a stronger source silently replace the screenshot's role in the learning history.

For each important item, distinguish:

- `来源内容`: directly visible in the material
- `我的理解`: the learner-facing explanation or connection
- `待验证`: formula, convention, claim, or implementation detail not yet confirmed

### Image Evidence Classes

Classify every important image before using it:

| 图片类型 | 可支持的内容 | 不可直接支持 |
|---|---|---|
| 教材、论文或官方文档截图 | 原文陈述、图示、局部公式线索 | 未核对的精确公式和普适结论 |
| 软件界面截图 | 可见接口、参数项、连接状态 | 控制性能和运行正确性 |
| AI 问答截图 | 学习解释线索 | 学术事实、公式来源、仿真验证 |
| 静态模型截图 | 可见模块和结构连接 | 动态行为、稳定性和性能 |
| 波形截图 | 来源和运行条件完整时的行为现象 | 缺少场景、参数和信号映射时的行为结论 |
| 手写笔记 | 学习脉络和个人推导线索 | 未经核对的正式公式或来源结论 |

Before a waveform supports a behavior claim, require the run scenario, inputs, parameters, solver or experimental conditions, stop time, signal names and units, and waveform provenance. Classify AI-generated explanations as `我的理解` or `待验证`, never as `来源内容` for an academic, formula, model-behavior, or simulation claim.

## 5. Learning-Note Output

Use the [shared routing rules](source-routing-and-incremental.md#route-by-page-purpose). For project work, retain image mapping and evidence checks inside the relevant project analysis. The topic outline below applies to standalone learning notes.

Organize by knowledge topic, not mechanically by date, file name, or course chapter. Prefer one cohesive note over many fragment pages.

Suggested skeleton:

```markdown
# <topic>学习要点

> [!summary] 回看入口
> 核心问题、主要结论、前置知识、适用范围、常见误区、下一项最小验证。

## 资料护照

## 我形成的总体框架

## 关键知识点

### 直觉理解

### 数学表达与变量物理意义

### 工程含义

## 最容易出错的约定或误区

## 可复现验证清单

## 图片来源映射

## 待验证与后续提升

## 相关页面
```

Adapt headings to the topic; do not force empty sections.

When executable material helps learning, include only a minimal reproducible example with prerequisites, complete code, explicit edit points, a run command, expected observations, and boundary cases. Record the software environment and actual output only when the code was run. Label an unrun example as learner practice or a proposed verification task, and distinguish it from agent-run evidence and target-hardware evidence.

## 6. Evidence Updates And Page Scope

Learning notes may preserve incomplete understanding. Keep checked concepts and formulas in the relevant topic note, with their conventions, source anchors and current evidence. Stronger evidence updates the note in place; it does not trigger a separate concept or formula page.

Route single-paper reading to literature. Use the shared project and run guidance for project-specific preparation or documented execution. Keep local questions in context unless an independent synthesis is explicitly requested.

Link relevant existing pages without copying their full content or modifying them outside the exact plan. Preserve the learning path when a claim remains uncertain, and state the next useful check.

## 7. Planning Additions

Use [wiki-write-contract.md](wiki-write-contract.md) for the user-facing plan. Check the following items where applicable. Show additional details only when they affect the proposed content, evidence limits, scope or user decision. Keep all applicable analysis and verification steps.

```text
学习单元边界：
是否包含多个课程、作者或平台：
本次逻辑学习单元：
明确排除的其他资料单元：
图片总数与排序依据：
图片证据分类：
AI 问答或个人解释材料：
用于补全连续性的教材、课程或权威来源：
静态模型截图：
波形证据及运行条件：
各类图片允许支持的结论：
拟创建学习笔记：
拟修改的索引或主题入口：
完整来源映射计划：
正文嵌入图片及用途：
来源内容 / 我的理解 / 待验证的区分方式：
原页证据更新与仅供后续任务的综合候选（如有）：
回看入口：核心问题 / 结论 / 前置知识 / 适用范围 / 常见误区 / 下一项验证
代码或练习证据：Agent 已运行 / 学习者练习 / 目标平台验证 / 不适用
```

## 8. Verification Additions

In addition to `references/wiki-write-contract.md`, verify:

- every input image is represented in the source map or explicitly excluded with a reason
- every embedded image exists and supports the nearby explanation
- `来源内容`, `我的理解`, and `待验证` remain distinguishable
- AI-generated explanations are not treated as formula, literature, model-behavior, or simulation evidence
- static model screenshots support structure-level claims only
- waveform claims include scenario, run conditions, signal mapping, and provenance
- formulas state conventions and variable meanings; uncertain formulas remain `待验证`
- learning notes preserve useful context without duplicating existing detailed analyses
- planned links to existing notes and indexes resolve without unauthorized backlink edits
- no unselected course, author, platform, or topic was incorporated into the note
- the review block supports later recall without overstating evidence maturity
- every executable example states its evidence level and does not present expected output as an observed result
