function C = cells_8618()
% Public data sheets [DS]; OCV of the silicon cells is a study curve whose mean equals the sheet's nominal voltage [ASM].
% DC resistance = 1.9 x 1 kHz AC value [ASM]; P45B is the DC value used in v2.
si = [2.80 3.02 3.12 3.22 3.30 3.36 3.43 3.53 3.65 3.79 3.95 4.18]; soc = [0 .05 .1:.1:1]; m = trapz(soc,si);
nm = [3.00 3.33 3.45 3.55 3.62 3.67 3.74 3.84 3.94 4.03 4.11 4.20];
C(1) = mk('P45B',4.5,16.2,.0700,.015,45,nm);
C(2) = mk('SA112',6.5,22.5,.0720,1.9*.022,13,si*3.46/m);
C(3) = mk('SA08',11.05,37.57,.1065,1.9*.006,54,si*3.40/m);
C(4) = mk('SA88',10.2,35.19,.0965,1.9*.002,102,si*3.45/m);
end
function s = mk(n,Ah,Wh,kg,R,I,ocv), s = struct('name',n,'Ah',Ah,'Wh',Wh,'kg',kg,'Rdc',R,'Imax',I,'ocv',ocv); end
