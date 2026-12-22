function P = av_shaft(p,mass,v,climb,h)
rho = 1.225*(1-2.25577e-5*h)^4.25588;
W = mass*p.g; q = .5*rho*v^2*p.S;
lift = W*sqrt(1-(climb/v)^2);
P = max(0,q*p.cd0+p.k*lift^2/q+W*climb/v)*v/p.etaProp;
end
