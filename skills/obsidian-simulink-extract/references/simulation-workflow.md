# Simulink Simulation Workflow

Read this reference only for an explicitly requested behavior-level run.

## Run Contract

Before simulation, present the concrete scenario and obtain confirmation. Include:

- model and configuration;
- initialization and required dependencies;
- inputs, operating point and parameter overrides;
- solver, step policy and stop time;
- signals, names, units and sample policy;
- expected reports, data and waveform outputs;
- callback or side-effect risks.

Run only the confirmed scenario. Do not save the source model. If preflight blocks execution, record `simulation_requested: true`, `simulation_executed: false`, and `simulation_status: blocked` with the reason.

## Evidence

For an executed run, create `run_report.md` and declare it as a conditional artifact. Add `signals.md`, `waveforms/`, or `simulation_data/` only when included in the confirmed scope. Record actual solver settings, stop time, inputs, parameters, warnings, errors, signal mapping, and observed results.

Use only these metadata tuples:

| requested | executed | status |
| --- | --- | --- |
| `false` | `false` | `not-requested` |
| `true` | `false` | `blocked` |
| `true` | `true` | `passed` |
| `true` | `true` | `failed` |

`failed` means a run was executed and failed or produced a failed result. `blocked` means it was not executed. Simulation evidence is not hardware or experimental evidence.

## Completion

Verify source immutability after the run, all declared behavior artifacts, explanations for missing or failed outputs, and consistency between metadata and the run report. Do not generalize conclusions beyond the confirmed scenario.
