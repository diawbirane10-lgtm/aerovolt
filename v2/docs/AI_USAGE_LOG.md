# Generative AI usage log

Tool: Claude (Anthropic), run as a coding agent on the student's PC. Human role: Birane Diaw, supervisor, sets the goal, the constraints and the decisions. The AI wrote the scripts, ran MATLAB R2024a and reviewed its own work. **No independent human review has been done yet.** Nothing here is a hardware measurement.

## 22 December 2026

| Step | What the AI did | What went wrong or was found | How it was checked |
|---|---|---|---|
| Replay | Ran the v2 scripts in MATLAB against the Octave tables | Only the H3 Monte Carlo threshold moved (248.9 to 247.9 kg, other random generator) | Table by table comparison |
| Channel rating | Built the 4-channel Simscape model | First flight FAILED (99.25 % energy served): the reduced model sized the channels at sea level, but climb power peaks at 1800 m. Rating raised by about 4 % | Same flight repeated after the fix |
| Battery | Generated the 214s43p pack with Simscape Battery | A single 43p module of 107 cells in series was too large to generate; split into 18 modules | Checks B1 to B5 |
| Battery bench | Wrote the discharge test | First run gave a resistance of -82.1 mohm: the AI had wired the source in reverse and was charging the pack | Expected value has the opposite sign; rewired and repeated |
| 28 V converter | Averaged model with local battery | Current source polarity reversed; then chattering near 500 V; then overcharge of the local battery | Voltage traces; progressive foldback, 27.3 V set point |
| Metrics | Automatic PASS/FAIL | Three errors by the AI: swapped position and altitude columns, temperature judged after landing, climb test counted as level flight. Later, arrival judged one sample too early | Reading the time series, not only the PASS flag |
| Control laws | Best-glide rule and receding-horizon MPC with monitor and fallback | On identical packs the MPC does NOT beat the simple rule. The result is kept | Criterion A3, written before the flights |
| Damping | Optimised compensator | Saves capacitance but its disk margin falls from 1.33 to 0.44: rejected | Stability margin, not capacitance alone |
| Stability test | First method looked for a steady state on every variant | It blocked on the undamped network, which never settles. The operating point is now taken on the damped network | Common points agree within 0.02 1/s |
| Fault window | 5 % settling time | Gave a false failure in climb: live channels were already at their limit, so the reference step was almost zero. Metric floor added, flights repeated | Power traces before and after the fault |
| Aged pack | New criterion A5 written before the flights, to give the MPC a fair chance | The MPC loses again (-0.40 point) | Same flight with the simple rule |
| Diagram layout | Blocks overlapped | Rearranged by script | Flight repeated: same final charge to every digit |
| Literature | Web and GitHub search | Found patent US 12006048 on dual-fed motors: the topology is not claimed as new | Patent text |
| 8,618 kg architecture | Swept cells, wing, speed and generator size at fixed take-off mass | With the repository wing NO design passed (best 4,377 kg against 4,400). The threshold was kept; the wing was then aligned with a real 19-seat aircraft whose empty mass is also quoted against us | Public data sheets, 1 s time step check |
| Reserve hold | Computed the 30 min hold | First version flew at 50 m/s, too close to stall. Minimum raised to 60 m/s, which penalises the design | Stall speed estimate |
| First sizing script | Second-by-second loops | More than 10 min without a result; rewritten in vector form: 9 s | Same equations, checked at 1 s |
| Fast windows | Settling time | False failure (1,001 ms): the flight law changed the demand 1 s after the fault. Repeated at constant demand, as in the first study | Time traces |
| Generator rectifier | Voltage droop and power limit | Poles showed poor damping (-16 1/s) on a channel without pack: FAILED. Bus-forming set point added | Poles and full rerun |
| Headwind | Flight law | 'Nearest field' in kilometres failed (9.0 %). The law now compares flight times | Same case repeated, plus the worst fault point |
| One-command run | Chained every script | Crashed: a legacy random generator call in one script blocked a later one. Never visible when steps ran alone | Complete rerun from zero |
| Generator set point, second fix | Switched to 720 V when a pack current fell to zero | Wrong: two HEALTHY channels were caught during the reserve hold (30 kW instead of 75). The test still passed (14.9 %), so only reading the traces showed it. Now driven by the pack contactor state (23.6 %) | 27 flights, windows and poles rerun |

## Rules used

1. Acceptance criteria are written before the runs (`simscape/CRITERES.md`); later additions are dated.
2. A failure is published with its cause. A threshold is never moved to obtain a PASS.
3. Simulation, literature data and hypotheses are labelled separately.
