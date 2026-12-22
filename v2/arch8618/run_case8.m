function [r,o] = run_case8(name,edit)
% One flight of the 8 618 kg aircraft. edit changes the data structure q (faults, wind, hold, ageing...).
warning('off','all'); q = edit(av_sim_params_8618()); assignin('base','q',q); w = tic; load_system(fullfile(fileparts(mfilename('fullpath')),'aerovolt_8618'));
o = sim('aerovolt_8618'); f = squeeze(o.flight.signals.values).'; t = o.flight.time; e = f(end,:); lost = find(q.tLoss<1e5); ok = setdiff(1:4,lost); fault = ~isempty(lost);
vi = o.vi.signals.values(o.vi.time>1,:); g = o.pgen; r.case = string(name); r.lost = str2double(['0' char('0'+lost)]); r.genset = double(q.Pgen>0);
r.min = t(end)/60; r.arrived = (~fault && e(1)>=q.km*1000-200) || (fault && e(7)>=0 && e(1)>=e(8)+e(9)-200 && e(2)<=100);
r.soc_low = 100*min(e(13+ok)); r.T_max = max(max(f(:,12))); r.minV = min(min(vi(:,ok))); r.maxV = max(max(vi(:,ok))); r.cell_A = max(max(abs(vi(:,4+ok))))/q.np;
r.v28 = min(min(o.v28.signals.values)); z = 3:numel(t); if fault, z = find(t>e(7)+10+60*(e(10)<100)); end
r.served = 100*sum(f(z,6))/max(1,sum(f(z,5))); r.gradient = NaN; if e(10)<100, r.gradient = e(10); end
r.fuel_kg = .40*trapz(g.time,sum(g.signals.values,2))/3.6e6; r.cpu_s = toc(w);
base = r.arrived && r.T_max<=60 && r.cell_A<=q.Imax && r.v28>=22 && r.minV>=560;
if fault, r.pass = base && r.soc_low>=10 && ~(r.gradient<2); elseif q.hold>0, r.pass = base && r.soc_low>=10; else, r.pass = base && r.soc_low>=20 && r.served>=99.9; end
end
