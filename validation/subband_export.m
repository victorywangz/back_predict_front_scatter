validationDir = fileparts(mfilename('fullpath'));
cd(fullfile(validationDir,'..','UWC_Sphere_Channel'));
load(fullfile(validationDir,'refined.mat'),'fine','local');
for i=1:2
    q=local.links(i);
    fprintf('Narrow case %d, z %.6f, cover %.4f\n',i,q.geometry.z,q.geometry.coverage0);
    disp([q.spectra.peakSpacing; q.spectra.dipSpacing]);
    m=[q.compare.peaks]; n=[q.compare.dips];
    disp([m.f1; m.shiftP95F1; n.f1; n.shiftP95F1]);
end
fine.caseNames=["验证：部分覆盖","验证：恰好全覆盖"];
folder=uwcExport(fine,validationDir);
fprintf('FINER_EXPORT %s\n',folder);
fig=uwcSphereGUI('off');
fields=getappdata(fig,'ParameterFields');
fields.fMin.edit.Value=7.5;
fields.fMax.edit.Value=11.6;
fields.samples.edit.Value=1641;
runButton=findall(fig,'Tag','runSimulation');
callback=runButton.ButtonPushedFcn;
callback(runButton,[]);
problem=getappdata(fig,'SimulationError');
if ~isempty(problem)
    rethrow(problem);
end
fig.Visible='on';
drawnow
exportapp(fig,fullfile(validationDir,'subband-preview.png'));
folder=uwcExport(getappdata(fig,'SimulationResult'),validationDir,getappdata(fig,'SpectrumAxes'));
fprintf('SUBBAND_EXPORT %s\n',folder);
delete(fig);
