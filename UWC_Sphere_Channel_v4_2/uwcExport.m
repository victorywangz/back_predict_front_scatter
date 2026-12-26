function folder = uwcExport(result,parent,axesList)
%UWCEXPORT Save complex results, tooth-by-tooth matches and GUI plots.
if nargin < 3
    axesList = {};
end
stamp = char(datetime('now','Format','yyyyMMdd_HHmmss_SSS'));
folder = fullfile(parent,['UWC_' stamp]);
[ok,message] = mkdir(folder);
if ~ok
    error('uwc:ExportFolder','%s',message);
end
save(fullfile(folder,'simulation.mat'),'result');

f = result.frequency;
targets = ["forward_0","rx_angle_far","rx_scattered","rx_total"];
specNames = ["forward_0","back_180","rx_angle_far","rx_scattered","rx_total"];
spectra = cell(numel(result.links),1);
conditions = cell(numel(result.links),1);
metrics = cell(numel(result.links),numel(targets),2);
pairs = metrics;
teeth = cell(numel(result.links),numel(specNames),2);
for i = 1:numel(result.links)
    q = result.links(i);
    g = q.geometry;
    conditions{i} = table(i,result.caseNames(i),g.x,g.z,g.Rtr,g.Rt,g.Rr,g.theta,g.r0, ...
        g.coverage0,g.state,g.ray,g.excessTime,q.pointTail,'VariableNames', ...
        {'CaseID','Case','X_m','Z_m','Rtr_m','Rt_m','Rr_m','Theta_deg','FresnelRadius_m', ...
        'CenterCoverage','FresnelClass','RayClass','ExcessTime_s','ModalTail'});
    spectra{i} = table(repmat(i,size(f)),f,g.coverage,q.insertionDB, ...
        'VariableNames',{'CaseID','Frequency_Hz','FresnelCoverage','Insertion_dB'});
    complexData = [result.A0,result.A180,q.Atheta,q.H0,q.Hs,q.Hback,q.H];
    complexNames = ["A0_m","A180_m","ARx_m","H0","Hscattered","Hback_monostatic","Htotal"];
    if q.geometry.cylinder
        complexNames(1:3) = ["A0_sqrt_m","A180_sqrt_m","ARx_sqrt_m"];
    end
    for j = 1:numel(complexNames)
        spectra{i}.(complexNames(j)+"_Re") = real(complexData(:,j));
        spectra{i}.(complexNames(j)+"_Im") = imag(complexData(:,j));
    end
    for j = 1:numel(targets)
        m = q.compare(j);
        metrics{i,j,1} = metricRow(i,targets(j),"peak",m.peaks,m.correlation);
        metrics{i,j,2} = metricRow(i,targets(j),"dip",m.dips,m.correlation);
        pairs{i,j,1} = pairRows(i,targets(j),"peak",m.peaks.pairs);
        pairs{i,j,2} = pairRows(i,targets(j),"dip",m.dips.pairs);
    end
    for j = 1:numel(specNames)
        s = q.spectra(j);
        teeth{i,j,1} = toothRows(i,specNames(j),"peak",s.peaks,s,f,s.peakSpacing,s.peakCV,s.peakRegular);
        teeth{i,j,2} = toothRows(i,specNames(j),"dip",s.dips,s,f,s.dipSpacing,s.dipCV,s.dipRegular);
    end
end
writetable(vertcat(conditions{:}),fullfile(folder,'geometry.csv'),'Encoding','UTF-8');
writetable(vertcat(spectra{:}),fullfile(folder,'spectra.csv'),'Encoding','UTF-8');
writetable(vertcat(metrics{:}),fullfile(folder,'match_metrics.csv'),'Encoding','UTF-8');
writetable(vertcat(pairs{:}),fullfile(folder,'matched_teeth.csv'),'Encoding','UTF-8');
writetable(vertcat(teeth{:}),fullfile(folder,'detected_teeth.csv'),'Encoding','UTF-8');
optical = table(f,result.ka,imag(result.A0),result.opticalForward,imag(result.A180), ...
    real(result.opticalBack),imag(result.opticalBack),result.crossSection,result.orders, ...
    'VariableNames',{'Frequency_Hz','ka','Im_A0','Integral_A0','Im_A180','Integral_A180', ...
    'IntegralResidual_Imag','TotalCrossSection_m2','ModeOrder'});
if result.links(1).geometry.cylinder
    optical = renamevars(optical,'TotalCrossSection_m2','TotalScatteringWidth_m');
end
writetable(optical,fullfile(folder,'optical_theorem.csv'),'Encoding','UTF-8');

w = result.waveform;
waveforms = table(w.t,real(w.x),imag(w.x),real(w.y),imag(w.y), ...
    real(w.h),imag(w.h),real(w.h0),imag(w.h0),real(w.hs),imag(w.hs), ...
    'VariableNames',{'RelativeTime_s','Tx_I','Tx_Q','Rx_I','Rx_Q', ...
    'TotalCIR_I','TotalCIR_Q','FreeCIR_I','FreeCIR_Q','ScatteredCIR_I','ScatteredCIR_Q'});
writetable(waveforms,fullfile(folder,'waveforms.csv'),'Encoding','UTF-8');

if isfield(result,'angleSpectrum')
    s = result.angleSpectrum;
    angleSpectrum = table(s.frequency,repmat(s.theta,size(s.frequency)),s.txPSD,s.rxPSD, ...
        'VariableNames',{'Frequency_Hz','ScatteringAngle_deg','ReferenceTx_PSD','ScatteredRx_PSD'});
    writetable(angleSpectrum,fullfile(folder,'angle_lfm_psd.csv'),'Encoding','UTF-8');
end

names = ["far_field_forward","far_field_back","comb_detection","far_field_rx", ...
    "back_to_rx_scattering","back_to_rx_channel", ...
    "channel_spectrum","group_delay","impulse_response","fresnel_coverage","tx_spectrogram", ...
    "rx_spectrogram","waveforms","link_geometry","fresnel_3d","case_comparison", ...
    "optical_forward","optical_back","marston_figure2","angle_lfm_psd"];
for j = 1:numel(axesList)
    exportgraphics(axesList{j},fullfile(folder,names(j)+".png"),'Resolution',160);
end
end

function row = metricRow(i,target,tooth,m,corr)
row = table(i,target,tooth,m.backCount,m.forwardCount,size(m.pairs,1), ...
    m.precision,m.recall,m.f1,m.medianErrorHz,m.shiftMedianF1,m.shiftP95F1,corr, ...
    'VariableNames',{'CaseID','Target','Tooth','BackCount','ForwardCount','MatchedCount', ...
    'Precision','Recall','F1','MedianMismatch_Hz','ShiftMedianF1','ShiftP95F1','ResidualCorrelation'});
end

function rows = pairRows(i,target,tooth,pairs)
n = size(pairs,1);
rows = table(repmat(i,n,1),repmat(target,n,1),repmat(tooth,n,1), ...
    pairs(:,1),pairs(:,2),pairs(:,2)-pairs(:,1),'VariableNames', ...
    {'CaseID','Target','Tooth','BackFrequency_Hz','ForwardFrequency_Hz','Offset_Hz'});
end

function rows = toothRows(i,name,type,idx,s,f,spacing,cv,isRegular)
n = numel(idx);
rows = table(repmat(i,n,1),repmat(name,n,1),repmat(type,n,1), ...
    f(idx),s.level(idx),s.residual(idx),repmat(spacing,n,1),repmat(cv,n,1), ...
    repmat(isRegular,n,1),'VariableNames',{'CaseID','Spectrum','Tooth','Frequency_Hz', ...
    'Level_dB','Detrended_dB','MedianSpacing_Hz','SpacingCV','Regular'});
end
