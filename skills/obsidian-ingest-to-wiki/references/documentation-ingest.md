# Documentation Ingest

Use this reference for technical documentation, including datasheets, design reports and manuals kept with a project.

Documentation ingest should produce engineering-useful notes: procedure, parameters, assumptions, dependencies, operating notes, reproducibility path, and links to related models and existing notes. Do not treat documentation as a paper.

## Contents

1. Scope and preferred input
2. Passport additions and reading focus
3. Extraction and claim rules
4. Relation to simulation models
5. Wiki output and page skeleton
6. Planning additions
7. Verification additions

## 1. Scope

Applicable sources:

- operation manuals
- simulation instructions
- engineering notes
- parameter explanation documents
- model usage guides
- derived documentation packages from DOCX, PDF, MinerU, or similar extraction tools

Classify by purpose. Use the folder and project context to identify the source, and the extension to select a reader.

## 2. Preferred Input

Use a reliable matched derived package in its existing location when available. Follow the [shared package reading and source checks](source-routing-and-incremental.md#reading-documentation-and-slide-packages).

## 3. Type-Specific Passport Additions

Use the source identity, inspected-range and evidence baseline required by `wiki-write-contract.md`. Add these documentation-specific fields:

```text
提取工具：
原始格式：
关联模型、论文或资料：
适用模型或工程对象：
是否涉及可运行步骤：是 / 否 / 待确认
```

## 4. Reading Focus

Read the procedure, its prerequisites, parameters and units together. Check warnings, interface illustrations and the documented model or version when they affect whether a step can be reproduced.

## 5. Extraction Focus

Extract:

- document purpose
- applicable models, files, software versions, and toolboxes
- operating procedure
- simulation or experiment setup steps
- parameter names, units, defaults, ranges, and physical meanings
- signal names and observable quantities when explicitly stated
- dependencies and required files
- warnings, constraints, known issues, and version limitations
- figures, flowcharts, screenshots, and what claim each supports
- reproducible actions and expected observable results
- gaps, ambiguous instructions, and questions requiring model or raw-source verification

## 6. Claim Rules

Use cautious wording:

- Use `来源内容` for direct documentation claims.
- Use `我的理解` for inferred workflow, purpose, or engineering connection.
- Use `待验证：需要模型核查` when a claim depends on the corresponding `.slx` or model artifact.
- Use `待验证：需要运行验证` when a claim depends on successful simulation, experiment, or waveform evidence.

Stop rules:

- Do not treat documentation claims as peer-reviewed literature conclusions.
- Do not copy operation steps into wiki without explaining purpose and preconditions.
- Do not infer model behavior from documentation alone when the corresponding simulation model has not been checked or run.
- If a document references a model, parameter, figure, or waveform missing from the derived package, mark it as `to verify` or `suggest checking the model later`.
- If documentation and simulation model evidence disagree, record the conflict and use raw sources as final evidence.

## 7. Relation To Simulation Model Ingest

Documentation pages explain why and how to use models.

Simulation model pages explain what the model actually contains.

Link the two notes only if both exist and the exact edits are confirmed. In a fictional example, the guide links to `[[Reservoir model|model structure]]` to identify the affected subsystem. The model note links to `[[Reservoir guide|initial conditions]]` to explain setup.

Do not duplicate the full documentation summary into each model page.

## 8. Wiki Output

Follow [shared routing](source-routing-and-incremental.md#route-by-page-purpose). Use a topic note for general understanding and a project note for project-specific parameters, design decisions or preparation. Create a separate document note only when independently useful.

Instructions and published waveforms do not establish a local run. Apply the project evidence rules to actual execution. Keep local checks and comparisons in context. Independent synthesis requires explicit scope and its own exact plan.

Link relevant existing model or learning notes with purpose. Do not duplicate their detailed explanations or require extra content pages just to make every link reciprocal. Resolve material route ambiguity before writing.

## 9. Wiki Page Skeleton

```markdown
# <source-name>说明

## 资料护照

## 文档用途

## 适用范围与依赖

## 核心流程

## 参数与变量说明

## 关联模型或资料

## 图表与界面说明

## 可复现内容

## 工程注意事项

## 暂不能写的结论

## 与相关知识页的关系

## 待验证问题

## 来源锚点
```

## 10. Planning Additions

Use [wiki-write-contract.md](wiki-write-contract.md) for the user-facing plan. Check the following items where applicable. Show additional details only when they affect the proposed content, evidence limits, scope or user decision. Keep all applicable analysis and verification steps.

```text
关联模型页面：
使用的 derived 文件：
不会写入的结论：
需要模型核查的结论：
需要运行验证的结论：
```

## 11. Verification Additions

In addition to `references/wiki-write-contract.md`, verify:

- Important claims have anchors to actual derived or raw files.
- Operation steps include purpose and preconditions.
- Parameters without units are marked uncertain.
- Model behavior claims are not written without model or waveform evidence.
- The note links relevant existing model or learning notes without unauthorized content or backlink edits.
