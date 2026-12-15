# Semantic Review

Review selected pages by the current vault's declared roles. Keep assessed targets, context/evidence checks and repair outputs separate. Scanner results guide inspection; they do not prove technical correctness.

## Page Roles

| Role | Main checks |
| --- | --- |
| Learning | source versus interpretation; meaningful derivation; variables, axes, signs, normalization, units and conditions; useful open checks |
| Project note | project goal, design rationale, implementation stage, personal contributions, source and version links, verification status |
| Actual-run record | execution actually occurred, reproducible conditions and version, observed results or failure diagnostics, limited conclusions |
| Individual literature | one main note per source; accurate bibliography and actual reading coverage; author claims/evidence versus reader explanation and critique |
| Synthesis | original-source traceability; aligned comparison and metric conditions; independent versus repeated evidence; conflicts, uncertainty and judgment boundaries |

Do not apply generic concept-seed/mature-concept classifications or move content because evidence becomes stronger. One page can contain checked formulas and uncertain interpretations.

Judge projects by purpose, including those still in preparation. No run, separate record or optional section is required. Apply the same execution checks to an embedded result as to a separate run record. Distinguish failure during execution from a block before execution. Flag unsupported success claims, version mix-ups, unfair comparisons and unproven causes at the relevant claim, with uncertainty where evidence is incomplete. Check that project summaries point to the right records without duplicating detailed results.

For literature plus existing synthesis, inspect whether the synthesis preserves source limitations, whether repeated notes merely repeat one original result, whether updates may affect a specific existing conclusion, and whether detailed analysis or run history is maintained redundantly. Author citation context and short local comparisons can remain in the paper note. Do not require every literature note to link to a synthesis.

## Evidence And Verification Loop

Distinguish source reports, checked derivations, hypotheses, reviewer judgments, agent-run output, learner practice and target-platform evidence. Reading by the agent does not establish user mastery. Static models, textbook figures and author experiments do not establish a completed local run.

Check enough relevant original evidence to support a material defect or repair. A different object, coordinate convention, normalization, parameter set, metric window or operating condition may explain an apparent conflict. Call a contradiction confirmed only after relevant conditions are comparable. Otherwise describe it as pending verification with exact anchors and the missing check.

Missing evidence, unclear interpretation and evidence against a claim are different findings. Do not promote a local reading doubt into a research gap, or a gap into an innovation claim. Do not require an experiment on every page: a source check, derivation, explicit limitation or intentional deferral may be appropriate.

## Defects, Pending Checks And Candidates

1. Confirmed defect: give the exact page/location, inspected evidence, practical impact and smallest supported correction. Examples include a broken target, wrong source identity, demonstrably lost applicability condition or false local-execution claim.
2. Pending verification: state observed facts, uncertainty, evidence still needed and a specific check. Do not write the uncertain correction as established fact or inflate the confirmed-defect count.
3. Optional candidate: explain independent maintenance value. Repeated terms, few links, empty declared areas and no synthesis page are not themselves defects. A candidate need not be written.

Retain low-connectivity information as a review clue; an indexed, well-scoped note may need no extra links. A missing-link proposal requires a real useful target, not an invented placeholder. A duplicate literature note needs source-identity evidence such as title/author/DOI or original-file identity, not a similar filename alone.

For a synthesis candidate, report only useful details:

```text
候选问题：
涉及页面与来源锚点：
已有依据：
尚缺核查：
独立维护价值：
建议动作：讨论 / 转入 ingest / 暂缓
```

## Maintenance Versus New Reasoning

Lint may update an existing synthesis to correct source-demonstrable mistakes, restore an omitted citation or explicit condition, and repair navigation or labels. Include the exact edit and evidence in a confirmed plan.

Reassessing competing evidence, deciding a new method ranking, changing a research judgment or creating a synthesis is an ingest task. Mark the handoff instead of silently extending a repair. If a source check changes the proposed edit materially, revise only that item; unchanged independent repairs can continue.

## Report

State target paths, structural context, original evidence actually inspected, exclusions and scan status. Assign stable `LINT-###` IDs after merging machine results with semantic review. Keep confirmed defects, pending checks and optional candidates in separate totals. Each item states type, evidence, impact, proposed action and workflow. Several rule IDs for one package or cause remain visible but should not masquerade as multiple independent failures.

Prioritize confirmed defects by impact: P0 provenance danger; P1 broken navigation/traceability or false execution evidence; P2 maintainability or material consistency; P3 minor presentation. A machine severity does not turn an unresolved semantic candidate into a confirmed defect. No issue is required merely to fill every category.
