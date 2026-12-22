%% Battery parameters

%% ModuleType1
ModuleType1.SOC_vecCell = [0, .1, .25, .5, .75, .9, 1]; % Vector of state-of-charge values, SOC
ModuleType1.V0_vecCell = [3.5057, 3.566, 3.6337, 3.7127, 3.9259, 4.0777, 4.1928]; % Open-circuit voltage, V0(SOC), V
ModuleType1.V_rangeCell = [0, inf]; % Terminal voltage operating range [Min Max], V
ModuleType1.R0_vecCell = [.0085, .0085, .0087, .0082, .0083, .0085, .0085]; % Terminal resistance, R0(SOC), Ohm
ModuleType1.AHCell = 27; % Cell capacity, AH, A*hr
ModuleType1.thermal_massCell = 100; % Thermal mass, J/K
ModuleType1.NonCellResistanceParallelAssembly = 1 / 1000; % Parallel assembly non-cell resistance, Ohm

%% ModuleType2
ModuleType2.SOC_vecCell = [0, .1, .25, .5, .75, .9, 1]; % Vector of state-of-charge values, SOC
ModuleType2.V0_vecCell = [3.5057, 3.566, 3.6337, 3.7127, 3.9259, 4.0777, 4.1928]; % Open-circuit voltage, V0(SOC), V
ModuleType2.V_rangeCell = [0, inf]; % Terminal voltage operating range [Min Max], V
ModuleType2.R0_vecCell = [.0085, .0085, .0087, .0082, .0083, .0085, .0085]; % Terminal resistance, R0(SOC), Ohm
ModuleType2.AHCell = 27; % Cell capacity, AH, A*hr
ModuleType2.thermal_massCell = 100; % Thermal mass, J/K
ModuleType2.NonCellResistanceParallelAssembly = 1 / 1000; % Parallel assembly non-cell resistance, Ohm

%% ParallelAssemblyType1
ParallelAssemblyType1.SOC_vecCell = [0, .1, .25, .5, .75, .9, 1]; % Vector of state-of-charge values, SOC
ParallelAssemblyType1.V0_vecCell = [3.5057, 3.566, 3.6337, 3.7127, 3.9259, 4.0777, 4.1928]; % Open-circuit voltage, V0(SOC), V
ParallelAssemblyType1.V_rangeCell = [0, inf]; % Terminal voltage operating range [Min Max], V
ParallelAssemblyType1.R0_vecCell = [.0085, .0085, .0087, .0082, .0083, .0085, .0085]; % Terminal resistance, R0(SOC), Ohm
ParallelAssemblyType1.AHCell = 27; % Cell capacity, AH, A*hr
ParallelAssemblyType1.thermal_massCell = 100; % Thermal mass, J/K
ParallelAssemblyType1.NonCellElectricalResistance = 1 / 1000; % Non-cell electrical resistance, Ohm

%% Battery initial targets

%% ModuleAssembly1.Module1
ModuleAssembly1.Module1.iCell = 0; % Cell current (positive in), A
ModuleAssembly1.Module1.vCell = 0; % Cell terminal voltage, V
ModuleAssembly1.Module1.socCell = 1; % Cell state of charge
ModuleAssembly1.Module1.numCyclesCell = 0; % Cell discharge cycles
ModuleAssembly1.Module1.temperatureCell = 298.15; % Cell temperature, K
ModuleAssembly1.Module1.vParallelAssembly = repmat(0, 12, 1); % Parallel Assembly Voltage, V
ModuleAssembly1.Module1.socParallelAssembly = repmat(1, 12, 1); % Parallel Assembly state of charge

%% ModuleAssembly1.Module2
ModuleAssembly1.Module2.iCell = 0; % Cell current (positive in), A
ModuleAssembly1.Module2.vCell = 0; % Cell terminal voltage, V
ModuleAssembly1.Module2.socCell = 1; % Cell state of charge
ModuleAssembly1.Module2.numCyclesCell = 0; % Cell discharge cycles
ModuleAssembly1.Module2.temperatureCell = 298.15; % Cell temperature, K
ModuleAssembly1.Module2.vParallelAssembly = repmat(0, 12, 1); % Parallel Assembly Voltage, V
ModuleAssembly1.Module2.socParallelAssembly = repmat(1, 12, 1); % Parallel Assembly state of charge

%% ModuleAssembly1.Module3
ModuleAssembly1.Module3.iCell = 0; % Cell current (positive in), A
ModuleAssembly1.Module3.vCell = 0; % Cell terminal voltage, V
ModuleAssembly1.Module3.socCell = 1; % Cell state of charge
ModuleAssembly1.Module3.numCyclesCell = 0; % Cell discharge cycles
ModuleAssembly1.Module3.temperatureCell = 298.15; % Cell temperature, K
ModuleAssembly1.Module3.vParallelAssembly = repmat(0, 12, 1); % Parallel Assembly Voltage, V
ModuleAssembly1.Module3.socParallelAssembly = repmat(1, 12, 1); % Parallel Assembly state of charge

%% ModuleAssembly1.Module4
ModuleAssembly1.Module4.iCell = 0; % Cell current (positive in), A
ModuleAssembly1.Module4.vCell = 0; % Cell terminal voltage, V
ModuleAssembly1.Module4.socCell = 1; % Cell state of charge
ModuleAssembly1.Module4.numCyclesCell = 0; % Cell discharge cycles
ModuleAssembly1.Module4.temperatureCell = 298.15; % Cell temperature, K
ModuleAssembly1.Module4.vParallelAssembly = repmat(0, 12, 1); % Parallel Assembly Voltage, V
ModuleAssembly1.Module4.socParallelAssembly = repmat(1, 12, 1); % Parallel Assembly state of charge

%% ModuleAssembly1.Module5
ModuleAssembly1.Module5.iCell = 0; % Cell current (positive in), A
ModuleAssembly1.Module5.vCell = 0; % Cell terminal voltage, V
ModuleAssembly1.Module5.socCell = 1; % Cell state of charge
ModuleAssembly1.Module5.numCyclesCell = 0; % Cell discharge cycles
ModuleAssembly1.Module5.temperatureCell = 298.15; % Cell temperature, K
ModuleAssembly1.Module5.vParallelAssembly = repmat(0, 12, 1); % Parallel Assembly Voltage, V
ModuleAssembly1.Module5.socParallelAssembly = repmat(1, 12, 1); % Parallel Assembly state of charge

%% ModuleAssembly1.Module6
ModuleAssembly1.Module6.iCell = 0; % Cell current (positive in), A
ModuleAssembly1.Module6.vCell = 0; % Cell terminal voltage, V
ModuleAssembly1.Module6.socCell = 1; % Cell state of charge
ModuleAssembly1.Module6.numCyclesCell = 0; % Cell discharge cycles
ModuleAssembly1.Module6.temperatureCell = 298.15; % Cell temperature, K
ModuleAssembly1.Module6.vParallelAssembly = repmat(0, 12, 1); % Parallel Assembly Voltage, V
ModuleAssembly1.Module6.socParallelAssembly = repmat(1, 12, 1); % Parallel Assembly state of charge

%% ModuleAssembly1.Module7
ModuleAssembly1.Module7.iCell = 0; % Cell current (positive in), A
ModuleAssembly1.Module7.vCell = 0; % Cell terminal voltage, V
ModuleAssembly1.Module7.socCell = 1; % Cell state of charge
ModuleAssembly1.Module7.numCyclesCell = 0; % Cell discharge cycles
ModuleAssembly1.Module7.temperatureCell = 298.15; % Cell temperature, K
ModuleAssembly1.Module7.vParallelAssembly = repmat(0, 12, 1); % Parallel Assembly Voltage, V
ModuleAssembly1.Module7.socParallelAssembly = repmat(1, 12, 1); % Parallel Assembly state of charge

%% ModuleAssembly1.Module8
ModuleAssembly1.Module8.iCell = 0; % Cell current (positive in), A
ModuleAssembly1.Module8.vCell = 0; % Cell terminal voltage, V
ModuleAssembly1.Module8.socCell = 1; % Cell state of charge
ModuleAssembly1.Module8.numCyclesCell = 0; % Cell discharge cycles
ModuleAssembly1.Module8.temperatureCell = 298.15; % Cell temperature, K
ModuleAssembly1.Module8.vParallelAssembly = repmat(0, 12, 1); % Parallel Assembly Voltage, V
ModuleAssembly1.Module8.socParallelAssembly = repmat(1, 12, 1); % Parallel Assembly state of charge

%% ModuleAssembly1.Module9
ModuleAssembly1.Module9.iCell = 0; % Cell current (positive in), A
ModuleAssembly1.Module9.vCell = 0; % Cell terminal voltage, V
ModuleAssembly1.Module9.socCell = 1; % Cell state of charge
ModuleAssembly1.Module9.numCyclesCell = 0; % Cell discharge cycles
ModuleAssembly1.Module9.temperatureCell = 298.15; % Cell temperature, K
ModuleAssembly1.Module9.vParallelAssembly = repmat(0, 12, 1); % Parallel Assembly Voltage, V
ModuleAssembly1.Module9.socParallelAssembly = repmat(1, 12, 1); % Parallel Assembly state of charge

%% ModuleAssembly2.Module1
ModuleAssembly2.Module1.iCell = 0; % Cell current (positive in), A
ModuleAssembly2.Module1.vCell = 0; % Cell terminal voltage, V
ModuleAssembly2.Module1.socCell = 1; % Cell state of charge
ModuleAssembly2.Module1.numCyclesCell = 0; % Cell discharge cycles
ModuleAssembly2.Module1.temperatureCell = 298.15; % Cell temperature, K
ModuleAssembly2.Module1.vParallelAssembly = repmat(0, 12, 1); % Parallel Assembly Voltage, V
ModuleAssembly2.Module1.socParallelAssembly = repmat(1, 12, 1); % Parallel Assembly state of charge

%% ModuleAssembly2.Module2
ModuleAssembly2.Module2.iCell = 0; % Cell current (positive in), A
ModuleAssembly2.Module2.vCell = 0; % Cell terminal voltage, V
ModuleAssembly2.Module2.socCell = 1; % Cell state of charge
ModuleAssembly2.Module2.numCyclesCell = 0; % Cell discharge cycles
ModuleAssembly2.Module2.temperatureCell = 298.15; % Cell temperature, K
ModuleAssembly2.Module2.vParallelAssembly = repmat(0, 12, 1); % Parallel Assembly Voltage, V
ModuleAssembly2.Module2.socParallelAssembly = repmat(1, 12, 1); % Parallel Assembly state of charge

%% ModuleAssembly2.Module3
ModuleAssembly2.Module3.iCell = 0; % Cell current (positive in), A
ModuleAssembly2.Module3.vCell = 0; % Cell terminal voltage, V
ModuleAssembly2.Module3.socCell = 1; % Cell state of charge
ModuleAssembly2.Module3.numCyclesCell = 0; % Cell discharge cycles
ModuleAssembly2.Module3.temperatureCell = 298.15; % Cell temperature, K
ModuleAssembly2.Module3.vParallelAssembly = repmat(0, 12, 1); % Parallel Assembly Voltage, V
ModuleAssembly2.Module3.socParallelAssembly = repmat(1, 12, 1); % Parallel Assembly state of charge

%% ModuleAssembly2.Module4
ModuleAssembly2.Module4.iCell = 0; % Cell current (positive in), A
ModuleAssembly2.Module4.vCell = 0; % Cell terminal voltage, V
ModuleAssembly2.Module4.socCell = 1; % Cell state of charge
ModuleAssembly2.Module4.numCyclesCell = 0; % Cell discharge cycles
ModuleAssembly2.Module4.temperatureCell = 298.15; % Cell temperature, K
ModuleAssembly2.Module4.vParallelAssembly = repmat(0, 12, 1); % Parallel Assembly Voltage, V
ModuleAssembly2.Module4.socParallelAssembly = repmat(1, 12, 1); % Parallel Assembly state of charge

%% ModuleAssembly2.Module5
ModuleAssembly2.Module5.iCell = 0; % Cell current (positive in), A
ModuleAssembly2.Module5.vCell = 0; % Cell terminal voltage, V
ModuleAssembly2.Module5.socCell = 1; % Cell state of charge
ModuleAssembly2.Module5.numCyclesCell = 0; % Cell discharge cycles
ModuleAssembly2.Module5.temperatureCell = 298.15; % Cell temperature, K
ModuleAssembly2.Module5.vParallelAssembly = repmat(0, 12, 1); % Parallel Assembly Voltage, V
ModuleAssembly2.Module5.socParallelAssembly = repmat(1, 12, 1); % Parallel Assembly state of charge

%% ModuleAssembly2.Module6
ModuleAssembly2.Module6.iCell = 0; % Cell current (positive in), A
ModuleAssembly2.Module6.vCell = 0; % Cell terminal voltage, V
ModuleAssembly2.Module6.socCell = 1; % Cell state of charge
ModuleAssembly2.Module6.numCyclesCell = 0; % Cell discharge cycles
ModuleAssembly2.Module6.temperatureCell = 298.15; % Cell temperature, K
ModuleAssembly2.Module6.vParallelAssembly = repmat(0, 12, 1); % Parallel Assembly Voltage, V
ModuleAssembly2.Module6.socParallelAssembly = repmat(1, 12, 1); % Parallel Assembly state of charge

%% ModuleAssembly2.Module7
ModuleAssembly2.Module7.iCell = 0; % Cell current (positive in), A
ModuleAssembly2.Module7.vCell = 0; % Cell terminal voltage, V
ModuleAssembly2.Module7.socCell = 1; % Cell state of charge
ModuleAssembly2.Module7.numCyclesCell = 0; % Cell discharge cycles
ModuleAssembly2.Module7.temperatureCell = 298.15; % Cell temperature, K
ModuleAssembly2.Module7.vParallelAssembly = repmat(0, 12, 1); % Parallel Assembly Voltage, V
ModuleAssembly2.Module7.socParallelAssembly = repmat(1, 12, 1); % Parallel Assembly state of charge

%% ModuleAssembly2.Module8
ModuleAssembly2.Module8.iCell = 0; % Cell current (positive in), A
ModuleAssembly2.Module8.vCell = 0; % Cell terminal voltage, V
ModuleAssembly2.Module8.socCell = 1; % Cell state of charge
ModuleAssembly2.Module8.numCyclesCell = 0; % Cell discharge cycles
ModuleAssembly2.Module8.temperatureCell = 298.15; % Cell temperature, K
ModuleAssembly2.Module8.vParallelAssembly = repmat(0, 12, 1); % Parallel Assembly Voltage, V
ModuleAssembly2.Module8.socParallelAssembly = repmat(1, 12, 1); % Parallel Assembly state of charge

%% ModuleAssembly2.Module9
ModuleAssembly2.Module9.iCell = 0; % Cell current (positive in), A
ModuleAssembly2.Module9.vCell = 0; % Cell terminal voltage, V
ModuleAssembly2.Module9.socCell = 1; % Cell state of charge
ModuleAssembly2.Module9.numCyclesCell = 0; % Cell discharge cycles
ModuleAssembly2.Module9.temperatureCell = 298.15; % Cell temperature, K
ModuleAssembly2.Module9.vParallelAssembly = repmat(0, 10, 1); % Parallel Assembly Voltage, V
ModuleAssembly2.Module9.socParallelAssembly = repmat(1, 10, 1); % Parallel Assembly state of charge

% Suppress MATLAB editor message regarding readability of repmat
%#ok<*REPMAT>
