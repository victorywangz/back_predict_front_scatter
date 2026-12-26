validationDir = fileparts(mfilename('fullpath'));
cd(fullfile(validationDir,'..','UWC_Sphere_Channel'));
p=uwcDefaults();
g=uwcGeometry(p,p.z);
r=uwcSimulate(p,[p.z,g.a-g.r0,g.a,0]);
disp(r.diagnostics);
disp(r.waveform.earlyEnergyDB);
for i=1:numel(r.links)
    q=r.links(i);
    fprintf('z %.5f cover %.4f\n',q.geometry.z,q.geometry.coverage0);
    peaks=[q.compare.peaks];
    dips=[q.compare.dips];
    disp([peaks.f1; [dips.f1]; [dips.shiftP95F1]]);
    disp([q.spectra.peakRegular; q.spectra.dipRegular]);
end
p.model='soft';
p.fMin=30*p.waterSpeed/(pi*p.diameter);
p.fMax=32.5*p.waterSpeed/(pi*p.diameter);
p.pulseSeconds=.02;
s=uwcSimulate(p);
disp([s.ka(1),s.ka(end),2*imag(s.A180(1))/g.a,max(2*imag(s.A180)/g.a)]);
disp(s.diagnostics);
save(fullfile(validationDir,'preliminary.mat'),'r','s');
