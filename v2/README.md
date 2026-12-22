# AeroVolt v2: does the aircraft still land after losing a battery?

MathWorks Excellence in Innovation, Project 200, Electrification of Aircraft. MATLAB and Simulink R2024a. **All results are simulations.** No hardware was tested.

**Latest result:** a second architecture keeps the aircraft inside the 8,618 kg limit of the 19-seat category for a 100 km trip. It uses four lighter packs (301 kWh) and a 300 kW standby generator that stays off in normal flight. It needs an airframe of at most 4,635 kg empty; with today's airframe mass it carries 13 or 14 passengers. See `arch8618/`.

Three options are studied together: four independent battery packs (storage), four separate 900 V DC channels (distribution) and ten dual-winding motors plus 28 V zones (loads).

| To do | Command | Time measured on a 4-core laptop |
|---|---|---|
| Reduced-order hypotheses | `run_all_hypotheses` | a few minutes |
| Build the Simscape model | `cd simscape; build_av_4ch` | about 2 min |
| One flight | `run_av_case(150,1,1060)` (km, lost pack, time of loss in s) | 1 to 3 min |
| One flight of the 8,618 kg aircraft | `cd arch8618; run_case8('S0',@(q) q)` | 1 to 3 min |
| Everything, both aircraft | `run_everything` | 77 min with 3 workers |

| Where | What |
|---|---|
| `simscape/CRITERES.md` | acceptance criteria, written before the runs (French) |
| `RAPPORT_SIMSCAPE.md` | results, failures, limits (French) |
| `simscape/results/` | every table used in the report |
| `results/` | original Octave reference, untouched |
| `results_matlab/` | same study in MATLAB after the channel rating fix |
| `docs/AI_USAGE_LOG.md` | how generative AI was used, including its mistakes |
| `arch8618/RAPPORT_8618.md`, `arch8618/CRITERES.md` | 8,618 kg architecture: results, failures, limits, criteria (French) |

Products used: Simulink, Simscape, Simscape Electrical, Simscape Battery, Stateflow, Simulink Control Design, Control System Toolbox, Robust Control Toolbox. Parallel Computing Toolbox is optional.
