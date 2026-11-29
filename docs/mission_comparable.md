# Comparable aero-electric missions

A single Simulink harness applies the same shaft and essential-load requests to DC, AC and mixed distribution. Each run has one finite 600 kWh nominal pack, the same 19-passenger airframe and ten equivalent propulsion channels. The three networks share a 20% battery reserve limit, a 1.5 MW battery terminal limit and the same motor torque envelope. The reference aircraft for Project 200 is [the MathWorks Air Taxi](https://www.mathworks.com/matlabcentral/fileexchange/64991-electric-aircraft-model-in-simscape). AeroVolt uses its own prescribed profiles and 19-passenger geometry.

| Prescribed profile | Delivered service | DC | AC | Mixed |
|---|---|---:|---:|---:|
| 75 km, full pack | Source energy with equal shaft and essential service, kWh | 216.65 | 219.64 | 218.50 |
| 150 km, full pack | Shaft service shortfall, s | 0 | 309 | 293 |
| 150 km, full pack | End SOC, % | 23.04 | 26.14 | 26.24 |
| 150 km, 95% initial SOC | Essential-service shortfall in this harness, s | 395 | 0 | 0 |

On the 75 km profile, all three paths deliver 196.27 kWh at the shaft and the same essential service. The DC path uses 2.99 kWh less than AC and 1.85 kWh less than mixed in this comparison. On the 150 km profile, the AC and mixed paths run into their motor-link voltage limit and deliver less shaft energy. Their lower source energy accompanies a service deficit. The full-pack DC case ends 3.04 SOC percentage points above the reserve floor. At 95% initial SOC, DC reaches that floor and the common traction pack stops supporting the essential equivalent. Emergency 28 V transfer is evaluated separately in the physical DC demonstrator.

## Model and evidence

- The map inputs are the [physical dynamometer measurements](../results/aerovolt_drive_points.csv). They cover 0, 50, 100 and 150 kW per channel at 3,000 rpm. Lower-SOC checks at 100 kW and 55% are withheld from the maps and verified within 3 V at the link, 100 W at the pack terminals and 0.2 W at the shaft.
- The harness couples the Simscape-derived motor-drive and network loss maps to an averaged battery equilibrium. Cable losses scale with inverse voltage squared. The rectifier term scales with voltage squared. Inverter and auxiliary conversion terms are estimated from the measured bench. The 28 V equivalent has a matched power request. The published [mission table](../results/aerovolt_comparable_mission.csv) records actual service, loss components, charge and energy balance. The script replays nine cases and verifies conservation and the shared mission request.
- The aircraft mass and installed power are held fixed for this comparison. The 38.98 kg listed in the results is the matched feeder copper in the physical unit bench. Aircraft-level converter, cooling, installation and protection masses are open. The AC and mixed compared topologies use the existing 480 V benchmark and its rectifier to the common drive. Hardware voltage selection, the optimized variable-frequency mixed path, thermal limits and transient failures need further tests. The harness follows a prescribed trajectory, so a deficit indicates that the commanded mission was unsupported.
- The [native MATLAB 3D figure](../results/aerovolt_mission3d.png) displays a conceptual DC architecture and time traces for the three paths. The aircraft shape is an illustration. The numeric labels and curves come from the saved Simulink replay.
- The [two-zone 900 V case table](../results/aerovolt_hvdc_two_node.csv) contains a separate transient experiment. Moving capacitance from the common node to the local propulsion zones changed the observed differential growth rate from +72.92 to −57.59 s⁻¹ at equal total capacitance of 6 mF. Integration of this placement into the aircraft mass and dynamic model remains open.

## Voltage follow-up

The [matched 480/600 V study](voltage_et_reserve.md) verifies that both higher-voltage paths can meet modeled service on the full-pack 150 km profile, at slightly higher energy than DC. It also exposes the shared reserve limit under a 95% start.

## Next comparison

At equal shaft and essential-service requirements, vary drive-link voltage headroom and start-of-flight SOC for all three networks. Verify the resulting envelope in Simscape at high power and weak battery voltage. Add installed hardware masses to the common flight loop, then replay the same fault and service requirements in all networks. Use the admissible cases to make recommendations for passengers, industry and public decision-makers.

## Recommendations from the modeled missions

- **Passengers.** Use route-specific evidence of range and reserve when assessing regional electric service. In the 150 km DC replay, changing the departure battery from 100% to 95% leaves 96 seconds of shaft-power demand unmet. The result motivates checking service and reserve data for the actual route. [Reserve sensitivity](voltage_et_reserve.md)
- **Industry.** Carry the DC architecture forward as the reference prototype. On the full-pack 150 km profile, it uses 3.20 kWh less than the 600 V mixed path and 4.09 kWh less than the 600 V AC path at matched service. This margin is about 1% of modeled source energy, so compare installed mass, cooling, and protection before selecting hardware. [Energy and matched service](../results/aerovolt_voltage_mission.csv)
- **Public decision-makers.** Support common test profiles for reduced departure charge and independent essential-power backup. The 95% departure exposes the reserve floor in the comparison. The separate DC experiment shows how to report zone voltage and source transfer under explicit power faults. Operational and environmental outcomes require further evidence. [Integrated fault results](aerovolt_circuit_integre.md)
