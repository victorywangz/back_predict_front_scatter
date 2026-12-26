validationDir = fileparts(mfilename('fullpath'));
cd(fullfile(validationDir,'..','UWC_Sphere_Channel_v2'));
assert(contains(which('uwcSphereGUI'),'UWC_Sphere_Channel_v2'));
files = dir('*.m');
for i = 1:numel(files)
    issues = checkcode(files(i).name);
    for j = 1:numel(issues)
        fprintf('%s:%d %s\n',files(i).name,issues(j).line,issues(j).message);
    end
end
fig = uwcSphereGUI('off');
failure = getappdata(fig,'SimulationError');
if ~isempty(failure)
    rethrow(failure)
end
d = getappdata(fig,'SimulationResult');
p = uwcDefaults();
assert(d.parameters.model=="soft" && d.links(1).geometry.x==0 && d.links(1).geometry.z==0);
assert(max(abs(d.ka([1,end])-[24;42]))<1e-10);
assert(d.diagnostics.opticalBack<1e-11);
reference = [30.64,31.423858,32.21];
checks = interp1(d.ka,4/p.diameter*imag(d.A180),reference,'pchip');
assert(max(abs(checks-[-1.0007,0,1.0006]))<0.002);
back = 4/p.diameter*imag(d.A180);
peaks = find(back(2:end-1)>back(1:end-2) & back(2:end-1)>back(3:end))+1;
period = median(diff(d.ka(peaks)));
assert(numel(peaks)>=5 && abs(period-pi)<0.02);
fprintf('Marston: %.7f / %.7f / %.7f; period %.3f; relative Eq.18 error %.3g\n', ...
    checks(1),checks(2),checks(3),period,d.diagnostics.opticalBack);
a = getappdata(fig,'SpectrumAxes');
assert(numel(a)==17 && all(abs(a{17}.XLim-[30,32.5])<eps(32.5)));
assert(a{16}.Legend.ItemTokenSize(1)>=36);
assert(sum([a{16}.Children(strcmp(get(a{16}.Children,'Type'),'line')).LineWidth]>=1.9)>=2);
fields = getappdata(fig,'ParameterFields');
menu = findall(fig,'Tag','geometryPreset');
model = findall(fig,'Tag','scatteringModel');
assert(strcmp(fields.thickness.edit.Enable,'off'));
fields.x.edit.Value = 0.75;
fields.z.edit.Value = -0.4;
oldRun = getappdata(fig,'SimulationResult');
menu.Value = 'full';
menu.ValueChangedFcn(menu,[]);
g = uwcGeometry(setfield(p,'x',0.75),0);
assert(abs(fields.z.edit.Value+(g.a-g.r0))<1e-10 && fields.x.edit.Value==0.75);
menu.Value = 'tangent';
menu.ValueChangedFcn(menu,[]);
assert(fields.z.edit.Value==-g.a);
menu.Value = 'clear';
menu.ValueChangedFcn(menu,[]);
assert(abs(fields.z.edit.Value+(g.a+g.r0))<1e-10);
menu.Value = 'partial';
menu.ValueChangedFcn(menu,[]);
assert(fields.z.edit.Value<0);
menu.Value = 'center';
menu.ValueChangedFcn(menu,[]);
assert(fields.x.edit.Value==0 && fields.z.edit.Value==0);
assert(isequaln(getappdata(fig,'SimulationResult'),oldRun));
fields.range.edit.Value = 200;
fields.z.edit.Value = 0.15;
menu.Value = 'full';
menu.ValueChangedFcn(menu,[]);
assert(strcmp(menu.Value,'custom') && fields.z.edit.Value==0.15);
fields.range.edit.Value = 6;
menu.Value = 'center';
menu.ValueChangedFcn(menu,[]);
fields.z.edit.Value = 0.125;
fields.z.edit.ValueChangedFcn(fields.z.edit,[]);
assert(strcmp(menu.Value,'custom'));

name = fieldnames(fields);
for i = 1:numel(name)
    fields.(name{i}).edit.Value = fields.(name{i}).edit.Value+1;
end
model.Value = 'elastic';
model.ValueChangedFcn(model,[]);
assert(strcmp(fields.thickness.edit.Enable,'on'));
reset = findall(fig,'Tag','resetDefaults');
reset.ButtonPushedFcn(reset,[]);
failure = getappdata(fig,'SimulationError');
if ~isempty(failure)
    rethrow(failure)
end
d = getappdata(fig,'SimulationResult');
for i = 1:numel(name)
    entry = fields.(name{i});
    assert(entry.edit.Value==p.(name{i})*entry.factor);
    assert(abs(d.parameters.(name{i})-p.(name{i}))<=2*eps(max(1,p.(name{i}))));
end
assert(strcmp(menu.Value,'center') && strcmp(model.Value,'soft'));
opt = findall(fig,'Tag','marstonTab');
assert(opt.Parent.SelectedTab==opt);
fig.Visible = 'on';
drawnow
root = validationDir;
exportapp(fig,fullfile(root,'v2-default.png'));
folder = uwcExport(d,root,a);
pngs = dir(fullfile(folder,'*.png'));
assert(numel(pngs)==17 && all([pngs.bytes]>1000));
assert(isfile(fullfile(folder,'marston_figure2.png')));
steel = findall(fig,'Tag','steelExample');
steel.ButtonPushedFcn(steel,[]);
failure = getappdata(fig,'SimulationError');
if ~isempty(failure)
    rethrow(failure)
end
d = getappdata(fig,'SimulationResult');
assert(d.parameters.model=="elastic" && abs(d.parameters.z-0.42)<1e-12);
assert(strcmp(fields.thickness.edit.Enable,'on'));
assert(d.links(1).geometry.state=="部分覆盖");
drawnow
exportapp(fig,fullfile(root,'v2-steel.png'));
delete(fig);
disp('Presets, reset of all parameters, legends, steel example and export passed.');
