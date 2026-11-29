# High-voltage pack opening at cruise

This R2024a experiment changes the contactor transition and the onset of propulsion power limiting in the [integrated model](aerovolt_circuit_integre.md). The four combinations run at maximum solver steps of 100 and 25 µs. The model topology and the 28 V control stay the same. The production model keeps its ideal contactor and the 550 V setting.

The [initial conditions](../results/aerovolt_contactor_trim.csv) come from the integrated 150 km mission at 1,699.99 s. The short trial holds the recorded shaft request at 642.24 kW through the pack opening. Across eight trials, the pre-event common link matches the recorded voltage within 0.003 V and the pack current within 0.005 A. This checks the electrical operating point of the trial. The trial ends 60 ms after the simulated pack opening and covers the transfer to the first reserve. The separate [switch refinement](switch_refinement.md) also covers the second reserve transfer.

The smooth setting uses an SPST conductance transition of width 0.6 V and threshold 0.2 V, driven by a 0.5 ms first-order signal filter. These are numerical sensitivity assumptions. The 525 V setting changes the native propulsion load block. The local filtered-voltage controller keeps its 540–550 V ramp. [MathWorks SPST switch](https://www.mathworks.com/help/releases/R2024a/sps/ref/spstswitch.html)

## Results

| Simulation setting at 25 µs | First reserve reaches 200 W | Minimum cockpit / forward |
|---|---:|---:|
| Ideal, 550 V | 9.813 ms | 26.86 / 26.87 V |
| Smooth, 550 V | 10.558 ms | 26.86 / 26.87 V |
| Ideal, 525 V | 9.471 ms | 26.86 / 26.87 V |
| Smooth, 525 V | 10.217 ms | 26.86 / 26.87 V |

The smooth switch delays the 200 W pickup by approximately 0.75 ms at either power-limiting setting. Changing the power-limiting setting to 525 V advances pickup by approximately 0.34 ms for either switch. The two essential voltages stay above 25.7 V. All eight runs report a solver minimum-step warning. The smooth case gives about 1.36 J of simulated switch dissipation over 60 ms, while the ideal case gives less than 0.1 mJ from modeled post-opening leakage. About 1.12 kA flows just before opening in both cases. That sensitivity to conductance modeling and the persistent warning leave the peak stress and dissipated energy unqualified for selecting hardware. For the ideal switch, the first sample at the opening uses the post-transition value. Mechanical motion, contact bounce, and arc extinction would require hardware data.

[Trial table](../results/aerovolt_contactor_study.csv) · [Current, voltage, and dissipation](../results/aerovolt_contactor_study.png)

## Reproduce

```matlab
addpath('tests')
run_aerovolt_contactor_study
```
