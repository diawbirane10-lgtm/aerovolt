function [p1,p2,shaft] = av_winding(x,q)
% Local control of one dual-winding motor: uses its two bus voltages only.
k0 = x(12); u = x(1); bias = x(1+k0);                     % x: throttle, 10 sharing biases, motor index, voltages
v = [x(13) x(14)]; mem = [x(15) x(16)]; slow = [x(17) x(18)];
avail = q.winding*min(1,max(0,(v-q.vMin)/(q.vFull-q.vMin)));
u = min(max(u,0),sum(avail));
s = min(1,max(0,.5+bias+(slow(1)-slow(2))/40));                % slow sharing favours the stronger channel
a = min(max(s*u,u-avail(2)),avail(1)); b = u-a;
shaft = [a;b]; el = shaft/q.etaDrive; dP = zeros(2,1);
for k = 1:2                                               % high-pass damping, bounded to 20 %
    vk = max(v(k),100); dP(k) = max(-.2*el(k),min(.2*el(k),q.damp*el(k)/vk*(v(k)-mem(k))));
end
p1 = el(1)+dP(1); p2 = el(2)+dP(2);
end
