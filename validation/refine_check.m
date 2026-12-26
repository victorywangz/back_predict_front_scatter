validationDir = fileparts(mfilename('fullpath'));
cd(fullfile(validationDir,'..','UWC_Sphere_Channel'));
load(fullfile(validationDir,'preliminary.mat'),'r','s');
p = uwcDefaults();
g = uwcGeometry(p,p.z);
z = [p.z,g.a-g.r0];
assert(all(abs([r.links(1:2).pointTail])<1e-10));
q = p;
q.samples = 3201;
q.extraOrders = 8;
fine = uwcSimulate(q,z);
assert(fine.diagnostics.opticalBack<1e-10);
for i = 1:2
    H = r.links(i).H;
    err = max(abs(fine.links(i).H(1:2:end)-H))/max(abs(H));
    assert(err < 1e-8);
    sc = fine.links(i).compare(3).dips;
    total = fine.links(i).compare(4).dips;
    fprintf('Fine case %d: H residual %.3g, dip F1 %.4f vs P95 %.4f, total %.4f vs %.4f\n', ...
        i,err,sc.f1,sc.shiftP95F1,total.f1,total.shiftP95F1);
end
w = uwcWaveform(r.frequency,r.links(2),p.pulseSeconds);
fprintf('Early gate partial %.4f dB; full %.4f dB\n',r.waveform.earlyEnergyDB,w.earlyEnergyDB);
A = 2*imag(s.A180)/g.a;
sample = interp1(s.ka,A,[30.64,31.423858,32.21],'pchip');
disp(sample);
assert(all(abs(sample-[-1.0007,0,1.0006])<0.002));

sub = p;
sub.fMin = 7500;
sub.fMax = 11600;
sub.samples = 1641;
gs = uwcGeometry(sub,p.z);
local = uwcSimulate(sub,[p.z,gs.a-gs.r0]);
for i=1:2
    q = local.links(i);
    fprintf('Subband case %d: peak CV %s, dip CV %s\n',i, ...
        mat2str([q.spectra.peakCV],3),mat2str([q.spectra.dipCV],3));
    fprintf('Subband case %d: regular peaks %s, dips %s\n',i, ...
        mat2str([q.spectra.peakRegular]),mat2str([q.spectra.dipRegular]));
end
save(fullfile(validationDir,'refined.mat'),'fine','local');
