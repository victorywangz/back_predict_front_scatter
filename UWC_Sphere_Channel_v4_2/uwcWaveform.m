function w = uwcWaveform(f,link,pulseSeconds)
%UWCWAVEFORM Band-limited, complex-baseband LFM referenced to Rtr/c.
df = f(2)-f(1);
B = f(end)-f(1);
if pulseSeconds < 3/B || pulseSeconds > 1/(3*df)
    error('uwc:PulseDuration', ...
        '当前频率网格下，LFM 时长须在 %.3f–%.3f ms 之间。',3000/B,1000/(3*df));
end
N = 2^nextpow2(4*numel(f));
Fs = N*df;
offset = (-N/2:N/2-1).';
t = offset/Fs;
M = (numel(f)-1)/2;
inBand = N/2+1+(-M:M).';
window = ones(size(f));
edge = max(2,round(0.08*numel(f)));
ramp = 0.5-0.5*cos(pi*(0:edge-1).'/(edge-1));
window(1:edge) = ramp;
window(end-edge+1:end) = flipud(ramp);
H = zeros(N,1);
S = H;
G = H;
H(inBand) = window.*conj(link.H./link.H0);
S(inBand) = window.*conj(link.Hs./link.H0);
G(inBand) = window;
tPulse = t(t>=0 & t<pulseSeconds);
x = zeros(N,1);
sweep = 0.75*B;
x(t>=0 & t<pulseSeconds) = sin(pi*tPulse/pulseSeconds).^2 .* ...
    exp(1i*pi*sweep*(tPulse-pulseSeconds/2).^2/pulseSeconds);
X = fftshift(fft(ifftshift(x)));
inverse = @(z) fftshift(ifft(ifftshift(z)));
w = struct('t',t,'Fs',Fs,'x',inverse(X.*G),'y',inverse(X.*H), ...
    'h',inverse(H),'h0',inverse(G),'hs',inverse(S),'pulseSeconds',pulseSeconds, ...
    'gateHalfWidth',1/B);
% Two-sided periodogram of the band-limited transmit pulse, on the baseband grid.
w.txPSD = abs(X(inBand).*window).^2/(Fs*numel(tPulse));
gate = abs(t)<=w.gateHalfWidth;
w.earlyEnergyDB = 10*log10(max(realmin,sum(abs(w.h(gate)).^2))/sum(abs(w.h0(gate)).^2));
w.earlyFraction = sum(abs(w.h(gate)).^2)/max(realmin,sum(abs(w.h).^2));
w.wrappedFraction = sum(abs(w.h(abs(t)>0.4/df)).^2)/max(realmin,sum(abs(w.h).^2));
w.groupDelay = -gradient(unwrap(angle(conj(link.H./link.H0))),2*pi*df);
w.groupDelay(link.insertionDB<-60) = NaN;

segment = min(N/4,max(32,round(Fs*min(pulseSeconds/5,0.002))));
fftLength = 2^nextpow2(2*segment);
freq = mean(f)+(-fftLength/2:fftLength/2-1).'*Fs/fftLength;
inside = freq>=f(1) & freq<=f(end);
timeLimits = [-0.18*pulseSeconds, min(0.47/df,2.0*pulseSeconds)];
centers = find(t>=timeLimits(1) & t<=timeLimits(2));
centers = centers(1:max(1,ceil(numel(centers)/150)):end);
centers = centers(centers>segment & centers<N-segment);
win = 0.5-0.5*cos(2*pi*(0:segment-1).'/(segment-1));
indices = centers.'+((0:segment-1).'-floor(segment/2));
tx = fftshift(fft(w.x(indices).*win,fftLength,1),1);
rx = fftshift(fft(w.y(indices).*win,fftLength,1),1);
reference = max(max(abs(tx(inside,:)),[],'all'),realmin);
w.specT = t(centers);
w.specF = freq(inside);
w.specTx = 20*log10(max(abs(tx(inside,:))/reference,1e-8));
w.specRx = 20*log10(max(abs(rx(inside,:))/reference,1e-8));
end
