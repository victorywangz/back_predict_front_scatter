validationDir = fileparts(mfilename('fullpath'));
cd(fullfile(validationDir,'..','UWC_Sphere_Channel'));
files = dir('*.m');
for i=1:numel(files)
    issues = checkcode(files(i).name);
    for j=1:numel(issues)
        fprintf('%s:%d %s\n',files(i).name,issues(j).line,issues(j).message);
    end
end
root = validationDir;
fig = uwcSphereGUI('off');
problem = getappdata(fig,'SimulationError');
if ~isempty(problem)
    rethrow(problem);
end
d = getappdata(fig,'SimulationResult');
assert(numel(d.links)>=5);
assert(d.diagnostics.opticalBack<1e-10);
assert(d.links(1).geometry.state=="部分覆盖");
assert(any(d.caseNames=="恰好全覆盖"));
q = d.links(d.caseNames=="恰好全覆盖");
assert(q.geometry.state=="恰好全覆盖" && abs(q.geometry.coverage0-1)<1e-10);
assert(q.geometry.coverage(1)<1 && q.geometry.coverage(end)==1);
assert(all(isfinite(d.waveform.specRx(:))));
assert(d.waveform.earlyFraction>0 && d.waveform.earlyFraction<=1);
fig.Visible = 'on';
tabs = findall(fig,'Type','uitabgroup');
group = tabs(numel(tabs));
for j=1:numel(tabs)
    if numel(tabs(j).Children)==6
        group=tabs(j);
    end
end
for j=1:numel(group.Children)
    group.SelectedTab=group.Children(j);
    drawnow
    exportapp(fig,fullfile(root,sprintf('gui-%d.png',j)));
end
folder = uwcExport(d,root,getappdata(fig,'SpectrumAxes'));
imgs=dir(fullfile(folder,'*.png'));
assert(numel(imgs)==16 && all([imgs.bytes]>1000));
t=readtable(fullfile(folder,'spectra.csv'));
assert(height(t)==numel(d.frequency)*numel(d.links));
metrics=readtable(fullfile(folder,'match_metrics.csv'));
assert(height(metrics)==numel(d.links)*8);
disp(folder);
fields = getappdata(fig,'ParameterFields');
fields.z.edit.Value = -d.links(1).geometry.z;
runButton=findall(fig,'Tag','runSimulation');
callback=runButton.ButtonPushedFcn;
callback(runButton,[]);
problem=getappdata(fig,'SimulationError');
if ~isempty(problem)
    rethrow(problem);
end
mirror=getappdata(fig,'SimulationResult');
assert(max(abs(mirror.links(1).H-d.links(1).H))<1e-12);
delete(fig);
disp('GUI, mirror geometry and export passed.');
