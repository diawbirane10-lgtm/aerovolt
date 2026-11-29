# AeroVolt

AeroVolt studies electrical architectures for an original 19-passenger commuter in [MathWorks Project 200](https://github.com/mathworks/MATLAB-Simulink-Challenge-Project-Hub/tree/main/projects/Electrification%20of%20Aircraft). It combines finite battery storage, DC/AC/mixed distribution and modeled propulsion and 28 V loads. The engineering question is which architecture can deliver the same flight services within energy and voltage constraints.

Open [AeroVolt.slx](AeroVolt.slx) in MATLAB R2024a with Simulink, Simscape and Simscape Electrical. The three tabs in this standalone circuit connect finite 900 V storage, distribution and essential-power reserve, and two traction groups. Run the model to see the response to a pack loss followed by first-reserve loss. The separate comparative harness uses Simscape-derived maps to replay AC, DC and mixed paths on the same mission.

```matlab
addpath('tests')
run_aerovolt_integrated
run_aerovolt_comparable_mission
view_aerovolt_mission3d(1700)
```

On the 75 km profile, all three networks meet the modeled service demand. DC uses **216.65 kWh**, compared with **219.64 kWh** for AC and **218.50 kWh** for mixed. At 150 km from a full pack, the DC path and both 600 V AC-link designs meet modeled service. The 480 V designs lose shaft power. The 95% start exposes a reserve limit. [Voltage sensitivity](docs/voltage_et_reserve.md) The aircraft is a simulation study. [Integrated circuit](docs/aerovolt_circuit_integre.md) · [Mission methods](docs/mission_comparable.md)

`models/` contains physical assumptions and control calculations. `tests/` contains the mission and two-zone transient harnesses. `results/` contains measurements, replay traces and figures.

**Generative AI.** Codex agents helped formulate the equal-capacitance control, independently checked the differential-mode calculation and challenged the H∞ controller selection. MATLAB and Simscape runs supplied the recorded evidence. [Two-zone results](results/aerovolt_hvdc_two_node.csv)

[Third-party notice](reference/MathWorks_Air_Taxi_LICENSE.md)
