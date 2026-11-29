# Fast windows around the AeroVolt power transfers

The study reuses the physical [integrated circuit](aerovolt_circuit_integre.md). At 1,699.99 s it saves the Simulink operating point. Each replay starts from the same state of the battery, branches, voltage filters and controllers. A short bridge from the finest first replay reaches 1,704.99 s for the second set of replays. The fault times stay at 1,700 s and 1,705 s.

The maximum solver step is varied over 100, 50 and 25 µs with a common relative tolerance. The voltage minima use each zone's native Simscape timestamps, including both values at repeated event times. Time below 25.7 V is estimated from the logged intervals. The code checks source conditions before each event and verifies each zonal battery individually after the second event. Power is measured at the relevant battery terminals.

The thresholds used to timestamp transfer are 200 W at the first reserve and 170 W across the two local batteries. Each marks an observable power pickup in its own event. The two thresholds represent different fractions of established power. The script also reports the first crossing of the old-source threshold and preserves solver diagnostics. The screens use 50-to-25 µs changes below 0.05 V for the voltage minima and 0.5 ms for threshold-crossing times.

Changing the solver configuration while restoring a saved operating point can restore block state and reset the solver history. Models must remain structurally identical. A replay with unchanged solver settings reproduced the common, cockpit and forward node voltages at the 1,699.99 s checkpoint with zero logged mismatch. [Simulink operating points in R2024a](https://www.mathworks.com/help/releases/R2024a/simulink/ug/model-operating-point-for-faster-simulation.html)

## R2024a results

Six replays reached their specified end times. On all six, both modeled essential zones stayed above 25.7 V. The minimum voltage margin is 1.14 V.

| Finest replay | Cockpit minimum | Forward minimum | Power pickup from command | Established battery power |
|---|---:|---:|---:|---|
| Pack opening at 1,700 s | 26.84375 V | 26.85196 V | 9.813 ms to 200 W | First reserve 597.37 W |
| First-reserve unavailability at 1,705 s | 26.84346 V | 26.85167 V | 249.996 ms to 170 W | Cockpit battery 117.48 W and forward battery 88.42 W |

The first reserve continues delivering power until the sampled transfer to the local batteries. The approximately 250 ms interval measures latency from the availability command to a source pickup threshold. The essential voltage stays above its design threshold throughout the interval.

The 50 to 25 µs change is less than 0.000001 V for either minimum and less than 0.001 ms for both time comparisons. The second event meets the screen without a solver minimum-step warning. In the first event a minimum-step warning persists at every tested step limit. Agreement of the 28 V minima supports the model's continuity result. The initial high-voltage switching waveform and peak stress remain open. [Measured results](../results/aerovolt_switch_refinement.csv) · [Convergence screen](../results/aerovolt_switch_refinement_comparison.csv) · [Plots](../results/aerovolt_switch_refinement.png)


A dedicated [contactor sensitivity study](contactor_study.md) revisits the first transfer from the recorded cruise operating point.

## Reproduce

```matlab
addpath('tests')
run_aerovolt_switch_refinement
```

The replay uses the model's averaged converter and switch representations. The 25.7 V threshold is AeroVolt's design check. Physical contact arcing, converter switching losses and equipment hold-up behavior remain outside this experiment.
