# Project Ingest

## 1. Scope And Routing

Use this guide to document or update a course project, engineering design, research reproduction, troubleshooting effort or actual simulation, firmware or hardware run. For a narrow question about one file, use the relevant source guide and stay within that question. Read-only requests end with the requested analysis.

Follow [shared routing](source-routing-and-incremental.md#route-by-page-purpose) and [page standards](wiki-page-standards.md). Keep transferable principles in topic notes and project-specific choices in the project account. A comparison between revisions can stay in the project. Use [synthesis](synthesis-ingest.md) only when the user requests a separate cross-source judgment.

## 2. Project Boundary And Source Relationships

Identify the goal, requested deliverable, relevant subsystem or phase and existing project and run notes. Follow actual references from the design or implementation to the parameters, code, hardware revision, data and supporting documents that affect the question. A shared folder, date or filename cannot establish the version used in a run.

Keep distinct sources identifiable even when they support one page. Count a raw original and its matched reading package once. Resolve consequential ambiguity in project identity or scope before relying on it. Continue independent work within the established scope.

## 3. Reading Strategy

Start with the design rationale and principal implementation. Trace critical assumptions through to the relevant results. Inspect supporting material where it affects a claim. For an update, check changed files and their consequences first. Disclose what was inspected and any gap that limits the outcome.

Use only the applicable methods from the [source guide list](../SKILL.md#find-and-read-sources). For example, read a project datasheet for ratings and conditions, a slide for the taught circuit and a model for the implemented values. Cite each where used. Reuse those methods without creating a note per file or launching unrelated full readings.

Use [Simulink package checks](simulation-model-ingest.md) for Simulink evidence. For PSIM, firmware and hardware, rely on inspectable project files, existing reports and records. State any format or tool limitation. Ingest does not authorize extraction, conversion, building, running, hardware access or source edits.

## 4. Evidence And Provenance

At claims where attribution matters, distinguish external designs and course demonstrations, learner notes, the user's own implementation, historical runs, agent analysis or derivation, and actual agent runs with separate authorization. Cite the file and relevant page, block, function, signal or data interval.

Do not infer authorship from possession, mastery from reading, execution from a model or successful build, or hardware performance from simulation. Tie saved results to the version and conditions they support. If the association is uncertain, describe only the visible observation and what remains unknown.

## 5. Engineering Analysis And Design Decisions

For consequential choices, connect the requirement, selected approach, documented rationale, assumptions, implementation and available checks. Label inferred rationale. Supply only the theory or derivation needed to explain a decision, with source anchors, units, conventions and limits. Flag material conflicts and propose a focused check without redesigning the system.

Select checks that matter to this project. For example, a software build may need dependency versions and regression inputs. A measurement may need calibration, uncertainty and sampling details. A control system may need coordinate conventions, timing, numeric range and actuator limits.

## 6. Project Notes And Experiment Records

Prefer one evolving main note for a complete project. A goal and usable design evidence are enough to start. Keep a small validation in context with the same evidence standard as a separate record. Split details only for independent reproduction, sustained updates or clearer reuse. A standalone experiment needs no parent note. Link summaries to the one detailed account and include backlinks only within confirmed scope.

Adapt the structure to the material. Preserve a useful course sequence or existing narrative. Omit empty sections.

- **项目笔记** — 目标与约束 → 系统原理 → 方案选择与计算 → 实现 → 验证与机理 → 调试与复盘 → 局限、后续工作及关联记录。
- **实验记录** — 目的与判断依据 → 对象与工况 → 设计与实际步骤 → 数据采集与处理 → 结果与讨论 → 结论边界、下一步及原始证据。

Plans and blocks before execution remain preparation. An actual failure can support a run record when conditions and diagnostics are available. Preserve the failure without claiming successful performance.

## 7. Experiment Design And Reproducibility

Recover the question, method rationale, any stated hypothesis and original acceptance criteria. Mark newly proposed tests or thresholds as suggestions. Never reconstruct an original target from the observed result.

For comparisons, identify the baseline, deliberate changes, measured outcomes and conditions held fixed. Check material differences in object, inputs, load, initial state, tuning, sampling, limits and evaluation windows. If several factors changed, bound the conclusion to the tested combination. A single functional check needs no artificial control group.

Record the settings needed to reproduce the observation, as applicable: model, firmware or board revision, tools and environment, dependencies, initialization, parameter overrides, operating point, disturbance timing, solver, step and stop time, PWM and sampling settings, equipment and measurement setup. Preserve deviations from the intended procedure and actual execution status. Identify missing details instead of filling them in.

## 8. Data And Result Analysis

Trace important metrics back to the original file, signal definition, polarity, units, scale, acquisition rate and bandwidth. State relevant preprocessing, filtering, offset removal, resampling, time alignment, analysis window, formula and threshold. Distinguish values calculated from data, software readings, screenshot estimates, source-reported results and independent calculations. Avoid precision beyond the evidence.

Use a plot or table when it clarifies a finding. Compare like quantities under stated conditions. Separate observations from explanations. Relate deviations to the expected mechanism, consider other plausible causes and identify a discriminating signal or check. An output waveform alone rarely isolates an internal cause.

## 9. Conclusions And Limitations

State what the evidence supports for the tested version and range, what remains unverified and why it matters. Consider only limitations that could change interpretation, such as idealization, parasitics, numerical resolution, delay, drift, measurement uncertainty or incomplete coverage. Recommend the smallest useful follow-up, specifying the change, observation and decision criterion. Leave execution to separately authorized work.

## 10. Incremental Updates And Engineering Lessons

Keep calculated, course, configured, coded and measured values distinct when they differ. Preserve meaningful reversals and reasons for changes. Do not carry a previous run's validation to a revised implementation without evidence.

Where records permit, reconstruct the symptom, hypothesis, diagnostic test, evidence, intervention, retest and outcome. Leave missing steps open. Capture verified personal contributions, technical difficulties, reusable lessons and remaining gaps. Prepare résumé wording or interview questions only on request.

## 11. Planning And Verification

Apply the [write contract](wiki-write-contract.md) without an extra project approval. Show project boundaries, actual coverage, key findings, evidence limits and page split where they affect the decision. Retain the exact path and action plan, maturity, index decision, attachments, log entry and verification. Keep detailed analysis in the note unless requested for review.

Check that important claims trace to the correct project, version and contributor. Verify that comparisons are fair or qualified, failures and unverified proposals remain explicit, and links lead to the intended records without duplicated results. Verify only the affected scope.
