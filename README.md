# AeroVolt — Multi-channel aircraft electrical power systems

AeroVolt is a simulation-based aircraft electrification study developed for [MathWorks Project 200 — Electrification of Aircraft](https://github.com/mathworks/MATLAB-Simulink-Challenge-Project-Hub/tree/main/projects/Electrification%20of%20Aircraft), within the MathWorks Global Student Challenge 2026. It investigates electrical power architectures for an original 19-passenger commuter aircraft, comparing DC, AC and mixed AC/DC distribution under equivalent prescribed mission demands.

The engineering objective is to deliver propulsion and essential onboard electrical services within finite battery-energy, voltage and power constraints, while examining fault response and electrical supply continuity.

## Reference architecture

The integrated [AeroVolt.slx](AeroVolt.slx) model implements a **multi-channel HVDC electrical architecture** with a common 900 V-class DC bus and two separately commanded propulsion groups, each representing five equivalent drive channels. The three interconnected Project 200 subsystems are:

| Subsystem | Model scope |
|---|---|
| Energy storage | Finite high-voltage battery pack, internal resistance, contactor and state-of-charge monitoring |
| Power distribution and management | HVDC feeders, local voltage-dependent power limiting, distributed capacitance, HV-to-28 V conversion, regulated first reserve and zonal backup batteries |
| Motor drives and electrical loads | Two propulsion groups (ten equivalent drive channels), high-voltage auxiliaries and essential 28 V onboard loads |

The channels share the main battery and common bus; they are not ten independent power sources. The integrated reference circuit uses DC distribution. AC and mixed AC/DC alternatives are studied in a separate comparable-mission harness using Simscape-derived operating-point maps.

[Integrated circuit and control strategy](docs/aerovolt_circuit_integre.md) · [Functional single-line diagram (QElectroTech)](design/qelectrotech/AEROVOLT-EL-01_Unifilaire.qet)

## Simulation evidence

### Architecture comparison at equivalent service

The comparative harness uses a nominal 600 kWh battery, ten equivalent propulsion channels, a 20% SOC reserve floor and a 1.5 MW battery terminal power limit. The following values are modeled source energy, not flight-test measurements.

| Prescribed mission (full initial charge) | DC | AC | Mixed AC/DC |
|---|---:|---:|---:|
| 75 km, matched propulsion and essential service | 216.65 kWh | 219.64 kWh | 218.50 kWh |
| 150 km, matched service with 600 V nominal AC-link alternatives | 408.85 kWh | 412.94 kWh | 412.05 kWh |

On the 150 km profile, the 480 V AC and mixed alternatives exhibit shaft-power shortfalls; the 600 V alternatives restore modeled service at full initial charge. Starting at 95% SOC exposes reserve-related service limits even in the DC and 600 V alternatives. DC remains the reference prototype, but its approximately 1% energy advantage on the matched 150 km mission is not sufficient to establish an aircraft-level optimum without installed mass, cooling and protection comparisons.

[Mission methodology](docs/mission_comparable.md) · [Voltage and reserve sensitivity](docs/voltage_et_reserve.md) · [Numerical results](results/aerovolt_voltage_mission.csv)

### Integrated fault-response simulation

The 2,100 s prescribed mission is also used to examine the loss of the main battery and the subsequent loss of the first regulated reserve. The separate zonal backup batteries sustain the modeled essential 28 V loads; the recorded minimum voltages are approximately 26.84 V (cockpit) and 26.85 V (forward zone). Propulsion is not maintained after main-pack isolation. These results demonstrate modeled electrical transfer, not continued safe flight.

[Fault-response evidence and limitations](docs/aerovolt_circuit_integre.md) · [Integrated mission results](results/aerovolt_integrated_mission.csv)

## Reproduce the simulations

Open [AeroVolt.slx](AeroVolt.slx) in **MATLAB R2024a** with Simulink, Simscape and Simscape Electrical. From the repository root:

```matlab
addpath('tests')
run_aerovolt_integrated
run_aerovolt_comparable_mission
run_aerovolt_comparable_mission("voltage")
view_aerovolt_mission3d(1700)
```

- `models/`: physical assumptions and control calculations.
- `tests/`: integrated, comparative mission and two-zone transient simulation harnesses.
- `results/`: recorded simulation outputs, replay traces and figures.
- `docs/`: technical methods, assumptions and limitations.
- `design/`: electrical design documentation.

## Current maturity and next steps

AeroVolt is a research-oriented simulation demonstrator, not a certified aircraft electrical system. The reference control uses local voltage-dependent power limiting; the separate two-node study compared it with H∞ control and identified a robustness limitation of the tested H∞ design. Adaptive, fuzzy and MPC supervisory strategies remain candidates for further evaluation.

Installed hardware mass, thermal and switching behavior, protection coordination, complete fault-envelope assessment, and real-time/HIL validation remain open. The mission trajectory is prescribed rather than solved aerodynamically after propulsion loss. Solver step-size warnings at switching events are documented in the integrated-circuit report.

## Generative AI

Codex agents helped formulate the equal-capacitance control, independently checked the differential-mode calculation and challenged the H∞ controller selection. MATLAB and Simscape runs supplied the recorded numerical evidence. [Two-zone results](results/aerovolt_hvdc_two_node.csv)

[Engineering portfolio](https://b-diaw.com) · [Third-party notice](reference/MathWorks_Air_Taxi_LICENSE.md)
