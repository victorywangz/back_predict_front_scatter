function s = uwcAngleSpectrum(result,theta)
%UWCANGLESPECTRUM Scattered LFM spectrum at fixed Tx and Rx target ranges.
validateattributes(theta,{'numeric'},{'real','finite','scalar','>=',0,'<=',90});
n = 0:size(result.angleTerms,2)-1;
g = result.links(1).geometry;
if g.cylinder
    basis = cosd(theta*n);
else
    u = cosd(theta);
    basis = ones(size(n));
    basis(2) = u;
    for j = 2:n(end)
        basis(j+1) = ((2*j-1)*u*basis(j)-(j-1)*basis(j-1))/j;
    end
end
hs = result.angleTerms*basis.';
% Use the original link's free-field reference at every angle.
tx = result.waveform.txPSD;
rx = tx.*abs(hs./result.links(1).H0).^2;
% Tx and Rx lie on opposite rays at zero scattering angle.
range = hypot(g.Rt-g.Rr,2*sqrt(g.Rt*g.Rr)*cosd(theta/2));
s = struct('theta',theta,'frequency',result.frequency,'txPSD',tx,'rxPSD',rx, ...
    'Hs',hs,'range',range);
end
