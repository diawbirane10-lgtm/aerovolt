function lib = build_av_battery()
% buildBattery also tries to save the pack object in av_pack.mat (over 8 min here, not needed: the .slx is complete).
% Cell > parallel assembly (43) > 17 modules 12s + 1 module 10s, in two half packs > 214s43p pack, Simscape Battery.
import simscape.battery.builder.*
here = fileparts(mfilename('fullpath')); lib = 'av_pack';
mm = @(x) simscape.Value(x/1000,'m');
tic; geometry = CylindricalGeometry(Radius=mm(10.85),Height=mm(70.2));      % [DS] INR21700
cell = Cell(Geometry=geometry);
cell.Mass = simscape.Value(.070,'kg'); cell.Capacity = simscape.Value(4.5,'A*hr'); cell.Energy = simscape.Value(16.2,'W*hr');
cell.CellModelOptions.BlockParameters.thermal_port = "model";
cell.CellModelOptions.BlockParameters.T_dependence = "no";
group = ParallelAssembly(Cell=cell,NumParallelCells=43,Rows=4,Topology="Hexagonal", ...
    InterCellGap=mm(1),ModelResolution="Lumped",NonCellResistance="On");
gap = {'InterParallelAssemblyGap',mm(1),'ModelResolution',"Lumped"};
m12 = Module('ParallelAssembly',group,'NumSeriesAssemblies',12,gap{:});
m10 = Module('ParallelAssembly',group,'NumSeriesAssemblies',10,gap{:});
half = {'InterModuleGap',mm(10)};
upper = ModuleAssembly('Module',repmat(m12,1,9),half{:});                 % 108 s
lower = ModuleAssembly('Module',[repmat(m12,1,8) m10],half{:});           % 106 s
assembly = [upper lower];
pack = Pack(ModuleAssembly=assembly,MassFactor=1/.72);                 % [ASM] cell-to-pack .72
fprintf('mass %s, capacity %s, energy %s, volume %s, models %d\n',disp2(pack.CumulativeMass), ...
    disp2(pack.CumulativeCellCapacity),disp2(pack.CumulativeCellEnergy),disp2(pack.PackagingVolume),pack.NumModels);
toc; mass = value(pack.CumulativeMass,'kg'); save(fullfile(here,'av_pack_mass.mat'),'mass');
buildBattery(pack,LibraryName=lib,Directory=here,MaskParameters="VariableNamesByType",MaskInitialTargets="VariableNames");
end
function s = disp2(v), s = sprintf('%.4g %s',value(v),string(unit(v))); end

