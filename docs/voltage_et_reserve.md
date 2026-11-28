# AC voltage and battery reserve study

The experiment changes feeder voltage while keeping the 19-passenger mission, finite pack, airframe mass, drive envelope and auxiliary power request fixed. It connects all three Project 200 branches in one mission, with physical operating points to check the coupled network and drive approximations.

## Simscape operating points

R2024a ran 32 physical cases at 3,000 rpm. The initial voltage campaign ran 20 of them. Eight 600 V cases at 90% initial SOC trained the maps at 0, 50, 100 and 150 kW per channel. Twelve lower-SOC runs stayed out of the maps. The reported shaft power, link voltage and losses come from conserving-port and dynamometer measurements. Pack charge and power balances close independently, and every run supplies the same 28 V service, about 552 W at the bench. [Physical results](../results/aerovolt_drive_voltage.csv)

| Architecture | 130 kW request, 30% SOC | Measured shaft | Mean DC link |
|---|---:|---:|---:|
| DC witness | 900 V pack class | 130.00 kW | 649.93 V |
| AC | 480 V nominal | 48.26 kW | 469.82 V |
| Mixed | 480 V nominal | 49.44 kW | 471.54 V |
| AC | 600 V nominal | 130.00 kW | 582.29 V |
| Mixed | 600 V nominal | 130.00 kW | 584.93 V |

The synthetic drive envelope requires 576.25 V at 130 kW. The 600 V physical margins are 6.04 V AC and 8.68 V mixed at this point. The 600 V settings are ratios referenced to the 900 V pack, so the source AC voltage falls with battery voltage. The 600/900 ratio exceeds the ideal sinusoidal PWM ceiling and stays below the ideal space-vector modulation ceiling. The converter models use averaged losses and do not validate switching, thermal limits or insulation. [MathWorks inverter model](https://www.mathworks.com/help/releases/R2024a/sps/ref/averagevalueinverterthreephase.html)

Six extra Simscape runs cross the inverter ratio with the rectifier loss rating. A 480 V inverter setting with a 600 V rectifier rating still delivers 48.26 and 49.44 kW. A 600 V inverter setting with a 480 V rectifier rating restores both outputs to 130 kW. With that 600 V setting and the weak pack, the measured sending voltages are about 436 V AC and 433 V mixed RMS line-to-line. The ideal SPWM ceiling gives only 98.14 and 100.13 kW. These controls identify the conversion ratio as the dominant cause in the averaged model. [Attribution controls](../results/aerovolt_voltage_attribution.csv) · [MathWorks rectifier model](https://www.mathworks.com/help/simscape-electrical/ref/averagevaluerectifierthreephase.html)


## Coupled mission results

Six additional runs reproduce the pack drop of ten balanced channels by applying 0.150 Ω at the single-channel bench, equivalent to 0.015 Ω at ten times the current. At 22% SOC and 65 kW per channel, DC and both 600 V paths deliver the commanded shaft power and hold the 28 V service. The measured drive links are 556.04 V DC, 498.86 V AC, and 500.38 V mixed. The 600 V cases have limited local headroom. This bench checks the common-pack static voltage approximation without simulating independent channel dynamics. [Shared-pack cruise witness](../results/aerovolt_voltage_reserve_bench.csv)

The 21 runs cover 75 km from a full pack, 150 km from a full pack and 150 km from 95% SOC. In the independent tests, the mission surrogate overestimated the link by up to 3.09 V AC and 1.90 V mixed at 600 V. The additional mission runs subtract these observed errors plus 2 V in the drive limiter. This is a transparent sensitivity, and output voltages and loss calculations remain unchanged by that allowance except through the power actually dispatched. [Held-out residuals](../results/aerovolt_voltage_holdout.csv)

| 150 km condition | DC | AC 480 | Mixed 480 | AC 600 | Mixed 600 |
|---|---:|---:|---:|---:|---:|
| Full pack, shaft shortfall | 0 s | 309 s | 293 s | 0 s | 0 s |
| Full pack, source energy | 408.85 kWh | Shortfall | Shortfall | 412.94 kWh | 412.05 kWh |
| Full pack, final SOC | 23.04% | 26.14% | 26.24% | 21.99% | 22.22% |
| 95% start, shaft shortfall | 96 s | 464 s | 448 s | 136 s | 131 s |
| 95% start, equivalent essential load shortfall | 395 s | 0 s | 0 s | 411 s | 407 s |

The full-pack verdict survives the two voltage allowances of 5.09 and 3.90 V. The 95% case reaches the 20% reserve floor for DC and both 600 V paths. At 480 V, the AC and mixed cases keep more charge by delivering less propulsion. The new witness covers the low-SOC cruise point down to 22% for DC and the 600 V layouts. The 20–22% region remains outside that operating-point evidence. The 28 V load in this harness is an aggregate equivalent. Independent rescue supply remains a separate physical test. [Mission table](../results/aerovolt_voltage_mission.csv) · [Plots](../results/aerovolt_voltage_mission.png)

The 900 V DC option remains the mission baseline. The 600 V cases qualify as full-pack alternatives for the modeled conditions. The next tests should compare the same fault, supported 28 V loads and installed mass using converter and cable data. Extending the operating envelope below 22% requires separate data.

## Reproduction

In R2024a with Simulink, Simscape and Simscape Electrical, from the project root.

```matlab
run_aerovolt_drive_points("voltage")
run_aerovolt_drive_points("attribution")
run_aerovolt_drive_points("reserve")
addpath('tests')
run_aerovolt_comparable_mission("voltage")
```
