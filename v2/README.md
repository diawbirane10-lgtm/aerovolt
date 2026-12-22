# AeroVolt v2: does the aircraft still land after losing a battery?

MathWorks Excellence in Innovation, Project 200, Electrification of Aircraft. MATLAB and Simulink R2024a. **All results are simulations.** No hardware was tested.

Three options are studied together: four independent battery packs (storage), four separate 900 V DC channels (distribution) and ten dual-winding motors plus 28 V zones (loads).

| To do | Command | Time measured on a 4-core laptop |
|---|---|---|
| Reduced-order hypotheses | `run_all_hypotheses` | a few minutes |
| Build the Simscape model | `cd simscape; build_av_4ch` | about 2 min |
| One flight | `run_av_case(150,1,1060)` (km, lost pack, time of loss in s) | 1 to 3 min |
| Everything | `run_all_simscape` | about 2 h (estimate: every step was run, but not yet in one single go); faster with `parpool(3)` |

| Where | What |
|---|---|
| `simscape/CRITERES.md` | acceptance criteria, written before the runs (French) |
| `RAPPORT_SIMSCAPE.md` | results, failures, limits (French) |
| `simscape/results/` | every table used in the report |
| `results/` | original Octave reference, untouched |
| `results_matlab/` | same study in MATLAB after the channel rating fix |
| `docs/AI_USAGE_LOG.md` | how generative AI was used, including its mistakes |
| `docs/VEILLE_CONCURRENTS.md` | competitors and prior art |

Products used: Simulink, Simscape, Simscape Electrical, Simscape Battery, Stateflow, Simulink Control Design, Control System Toolbox, Robust Control Toolbox. Parallel Computing Toolbox is optional.
