function design = compare_aeroVoltTwoNodeControl(plant)
% Tune the decentralized comparator and synthesize the full discrete H-infinity controller.
sampleTime = plant.Ts;
s = tf('s');
center = 2*pi*1200;
damping = .65;
band = (2*damping*center*s)/(s^2+2*damping*center*s+center^2);
w1 = c2d(.18+1.55*band,sampleTime,'tustin');
w2 = .35;
w3 = c2d((s/(2*pi*4000)+.08)/(s/(2*pi*14000)+1),sampleTime,'tustin');
[full,~,gamma] = mixsyn(plant,w1,w2,w3);
assert(~isempty(full) && isstable(feedback(plant*full,eye(2))), ...
    'H-infinity synthesis did not produce nominal internal stability.');
% A second frequency mesh keeps the reported comparison separate from tuning.
tuneFreq = 2*pi*logspace(log10(8),log10(.49/sampleTime),170);
reportFreq = unique([2*pi*logspace(log10(.1),log10(.49/sampleTime),520),pi/sampleTime]);
P = freqresp(plant,tuneFreq);
W1 = reshape(freqresp(w1,tuneFreq),1,[]);
W3 = reshape(freqresp(w3,tuneFreq),1,[]);
zDelay = exp(-1i*sampleTime*tuneFreq);
starts = [.55 .95 .35 .7 .45 1.15; .55 .95 .9 .48 .68 .43; ...
    0 .05 .15 -.12 .12 -.1; 0 .05 -.08 .13 -.17 .1; ...
    0 .3 .4 .5 -.2 .1; 0 .3 .5 .4 .1 -.2];
bestScore = inf;
best = [];
options = optimset('Display','off','MaxFunEvals',550,'MaxIter',410, ...
    'TolX',1e-5,'TolFun',1e-5);
for start = starts
    [candidate,score] = fminsearch(@objective,start,options);
    if score<bestScore
        bestScore = score;
        best = candidate;
    end
end
local = localController(best,sampleTime);
assert(isstable(feedback(plant*local,eye(2))),'No stable tuned local comparator.');
diagonalOnly = ss(blkdiag(full(1,1),full(2,2)));
plantTest = freqresp(plant,reportFreq);
W1test = reshape(freqresp(w1,reportFreq),1,[]);
W3test = reshape(freqresp(w3,reportFreq),1,[]);
design = struct('fixed',localController([.55 .55 0 0 0 0],sampleTime), ...
    'local',local,'hinf',ss(full),'diagonal',diagonalOnly,'gamma',gamma);
design.nominalGridScore = [scoreOnGrid(plantTest,freqresp(design.fixed,reportFreq),W1test,w2,W3test), ...
    scoreOnGrid(plantTest,freqresp(local,reportFreq),W1test,w2,W3test), ...
    scoreOnGrid(plantTest,freqresp(full,reportFreq),W1test,w2,W3test)];
design.localTuning = best;

    function score = objective(x)
        % K_j(z) = g_j + h_j*(1-z^-1)/(1-rho_j*z^-1).
        rho = .9*tanh(x(5:6));
        if any(abs(x(1:4))>3)
            score = 100+sum(x.^2);
            return
        end
        poles = pole(feedback(plant*localController(x,sampleTime),eye(2)));
        if any(abs(poles)>=1)
            score = 20+100*(max(abs(poles))-1);
            return
        end
        K = complex(zeros(2,2,numel(zDelay)));
        K(1,1,:) = x(1)+x(3)*(1-zDelay)./(1-rho(1)*zDelay);
        K(2,2,:) = x(2)+x(4)*(1-zDelay)./(1-rho(2)*zDelay);
        score = scoreOnGrid(P,K,W1,w2,W3);
    end
end

function K = localController(x,sampleTime)
rho = .9*tanh(x(5:6));
K = ss(diag(rho),eye(2),diag(x(3:4).*(rho-1)),diag(x(1:2)+x(3:4)),sampleTime);
end

function score = scoreOnGrid(P,K,W1,W2,W3)
identity = eye(2);
score = 0;
for k = 1:size(P,3)
    S = (identity+P(:,:,k)*K(:,:,k))\identity;
    value = norm([W1(k)*S; W2*K(:,:,k)*S; W3(k)*(identity-S)],2);
    score = max(score,value);
end
end
