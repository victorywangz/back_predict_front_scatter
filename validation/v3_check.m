validationDir = fileparts(mfilename('fullpath'));
cd(fullfile(validationDir,'..','UWC_Sphere_Channel_v3'));
files = dir('*.m');
for i = 1:numel(files)
    issues = checkcode(files(i).name);
    for j = 1:numel(issues)
        fprintf('%s:%d %s\n',files(i).name,issues(j).line,issues(j).message);
    end
end
fig = uwcSphereGUI('off');
errorInfo = getappdata(fig,'SimulationError');
if ~isempty(errorInfo)
    rethrow(errorInfo)
end
d = getappdata(fig,'SimulationResult');
p = d.parameters;
assert(p.model=="elastic" && p.fMin==8000 && p.fMax==10700);
assert(d.diagnostics.opticalBack<1e-10 && d.waveform.wrappedFraction<0.01);
assert(d.links(1).geometry.state=="部分覆盖");
assert(any(d.caseNames=="恰好全覆盖"));
s = d.links(1).spectra;
assert(s(1).peakRegular && s(2).peakRegular && numel(s(1).peaks)>=5 && numel(s(2).peaks)>=5);
assert(max([s(1:2).peakCV])<0.03);
for j = 1:2
    k = s(j).peaks;
    fprintf('Spectrum %d: %d peaks, spacing %.3f Hz, CV %.5f, residual %.2f..%.2f dB\n', ...
        j,numel(k),s(j).peakSpacing,s(j).peakCV,min(s(j).residual(k)),max(s(j).residual(k)));
    fprintf('  %g',d.frequency(k)); fprintf('\n');
end
for k = 1:numel(d.links)
    fprintf('Case %d z=%.4f coverage %.4f: peaks and dips F1 / P95\n',k,d.links(k).geometry.z,d.links(k).geometry.coverage0);
    cp = [d.links(k).compare.peaks];
    cd = [d.links(k).compare.dips];
    disp([cp.f1; cp.shiftP95F1; cd.f1; cd.shiftP95F1]);
end

fine = p;
fine.samples = 2*p.samples-1;
fine.extraOrders = 8;
finer = uwcSimulate(fine);
assert(max(abs(finer.links(1).H(1:2:end)-d.links(1).H))<1e-9);
for j = 1:2
    t = finer.links(1).spectra(j);
    assert(t.peakRegular && numel(t.peaks)==numel(s(j).peaks));
    assert(max(abs(finer.frequency(t.peaks)-d.frequency(s(j).peaks)))<3);
    assert(abs(t.peakSpacing-s(j).peakSpacing)<3);
end
assert(d.links(1).compare(1).peaks.f1>=0.9 && finer.links(1).compare(1).peaks.f1>=0.9);
fprintf('Fine mesh %.3f Hz: forward %.3f Hz, backward %.3f Hz, F1 %.3f\n', ...
    diff(finer.frequency(1:2)),finer.links(1).spectra(1).peakSpacing, ...
    finer.links(1).spectra(2).peakSpacing,finer.links(1).compare(1).peaks.f1);

root = validationDir;
fig.Visible = 'on';
drawnow
exportapp(fig,fullfile(root,'v3-default.png'));
axesList = getappdata(fig,'SpectrumAxes');
folder = uwcExport(d,root,axesList);
assert(numel(axesList)==19 && numel(dir(fullfile(folder,'*.png')))==19);
assert(isfile(fullfile(folder,'far_field_forward.png')) && isfile(fullfile(folder,'far_field_back.png')));
fields = getappdata(fig,'ParameterFields');
preset = findall(fig,'Tag','geometryPreset');
preset.Value = 'center';
preset.ValueChangedFcn(preset,[]);
assert(fields.x.edit.Value==0 && fields.z.edit.Value==0);
marston = findall(fig,'Tag','marstonExample');
marston.ButtonPushedFcn(marston,[]);
errorInfo = getappdata(fig,'SimulationError');
if ~isempty(errorInfo)
    rethrow(errorInfo)
end
reference = getappdata(fig,'SimulationResult');
assert(reference.parameters.model=="soft" && reference.links(1).geometry.z==0);
val = interp1(reference.ka,4/reference.parameters.diameter*imag(reference.A180), ...
    [30.64,31.423858,32.21],'pchip');
assert(max(abs(val-[-1.0007,0,1.0006]))<0.002);
reset = findall(fig,'Tag','resetDefaults');
reset.ButtonPushedFcn(reset,[]);
errorInfo = getappdata(fig,'SimulationError');
if ~isempty(errorInfo)
    rethrow(errorInfo)
end
again = getappdata(fig,'SimulationResult');
assert(isequal(again.parameters,d.parameters));
assert(isvalid(axesList{1}) && strcmp(axesList{1}.Visible,'on'));
assert(startsWith(string(axesList{1}.Title.String),"前向 0°"));
delete(fig);
fprintf('Default, refined grid, 19 plots, Marston preset, and reset verified.\nExport: %s\n',folder);
