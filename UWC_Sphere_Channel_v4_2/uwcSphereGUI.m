function fig = uwcSphereGUI(visibility)
%UWCSPHEREGUI Launch the underwater spherical-shell channel workbench.
if nargin == 0
    visibility = 'on';
end
folder = fileparts(mfilename('fullpath'));
helpers = {'uwcDefaults','uwcGeometry','uwcSimulate','uwcComb', ...
    'uwcCompareComb','uwcWaveform','uwcAngleSpectrum','uwcExport'};
missing = helpers(~cellfun(@(name) isfile(fullfile(folder,[name '.m'])),helpers));
if ~isempty(missing)
    error('uwc:MissingFiles','工程文件不完整，缺少 %s。请完整解压 ZIP 后运行 startUwcGUI.m。', ...
        strjoin(strcat(missing,'.m'),'、'));
end
addpath(folder,'-begin');
for k = 1:numel(helpers)
    expected = fullfile(folder,[helpers{k} '.m']);
    if ~strcmp(which(helpers{k}),expected)
        error('uwc:PathConflict','MATLAB 找到了其他版本的 %s。请运行本目录的 startUwcGUI.m 切换到正确目录。',helpers{k});
    end
end
defaults = uwcDefaults();
screen = get(groot,'ScreenSize');
width = min(1450,screen(3)-60);
height = min(870,screen(4)-85);
fig = uifigure('Name','球面与柱面水声信道仿真 v4.2', ...
    'Position',[max(15,(screen(3)-width)/2),max(30,(screen(4)-height)/2),width,height], ...
    'Color',[0.95 0.97 0.98],'Visible',visibility);

ink = [0.09 0.17 0.25];
muted = [0.32 0.40 0.48];
blue = [0.07 0.32 0.65];
amber = [0.77 0.29 0.08];
green = [0.02 0.48 0.37];
purple = [0.47 0.24 0.62];
pal = [blue;amber;green;purple;ink;0.05 0.56 0.72];
curveWidth = 1.9;
font = 'Microsoft YaHei';
last = [];
fields = struct();

root = uigridlayout(fig,[2 2],'RowHeight',{60,'1x'}, ...
    'ColumnWidth',{305,'1x'},'Padding',[10 10 10 10]);
header = uigridlayout(root,[2 1],'RowHeight',{30,18}, ...
    'Padding',[14 4 12 4],'RowSpacing',2,'BackgroundColor',[0.075 0.14 0.22]);
header.Layout.Column = [1 2];
titleLabel = uilabel(header,'Text','球壳遮挡水声信道仿真','FontSize',22, ...
    'FontWeight','bold','FontColor',[1 1 1],'FontName',font);
titleLabel.Layout.Row = 1;
uilabel(header,'Text','有限距离点源 · 弹性空心壳 · 前后向梳齿对照', ...
    'FontColor',[0.77 0.86 0.92],'FontName',font);

side = uigridlayout(root,[5 1],'Padding',[0 0 0 0],'RowSpacing',7, ...
    'RowHeight',{'1x',30,30,30,76});
side.Layout.Row = 2;
side.Layout.Column = 1;
inputs = uitabgroup(side);
geom = paramGrid(uitab(inputs,'Title','几何 / 频带'),11);
number(geom,1,'diameter','球壳外径 (m)',1);
number(geom,2,'thickness','球壳厚度 (mm)',1e3);
number(geom,3,'range','收发间距 Rtr (m)',1);
number(geom,4,'x','球心沿程偏移 x (m)',1);
number(geom,5,'z','球心垂向偏移 z (m)',1);
number(geom,6,'fMin','起始频率 (kHz)',1e-3);
number(geom,7,'fMax','终止频率 (kHz)',1e-3);
number(geom,8,'samples','频点数 (奇数)',1);
number(geom,9,'pulseSeconds','LFM 时长 (ms)',1e3);
preset = uidropdown(geom,'Items',{'自定义','部分覆盖','菲涅耳区恰好全覆盖','视线擦切','球心位于收发中点','无覆盖'}, ...
    'ItemsData',{'custom','partial','full','tangent','center','clear'},'Value','center', ...
    'FontName',font,'Tag','geometryPreset','ValueChangedFcn',@applyPreset);
preset.Layout.Row = 10;
preset.Layout.Column = [1 2];
geom.RowHeight{11} = 44;
caseGuide = uilabel(geom,'FontName',font,'FontColor',muted,'WordWrap','on');
caseGuide.Layout.Row = 11;
caseGuide.Layout.Column = [1 2];

mat = paramGrid(uitab(inputs,'Title','介质 / 模型'),14);
shape = uidropdown(mat,'Items',{'球面 · 三维球壳','柱面 · 无限长圆柱壳'}, ...
    'ItemsData',{'sphere','cylinder'},'FontName',font,'Tag','targetShape','ValueChangedFcn',@modelEdited);
shape.Layout.Row = 13;
shape.Layout.Column = [1 2];
model = uidropdown(mat,'Items',{'弹性空心壳','刚性边界','零声压边界'}, ...
    'ItemsData',{'elastic','rigid','soft'},'Value',char(defaults.model), ...
    'FontName',font,'Tag','scatteringModel','ValueChangedFcn',@modelEdited);
model.Layout.Column = [1 2];
number(mat,2,'waterSpeed','水中声速 (m/s)',1);
number(mat,3,'waterDensity','水密度 (kg/m³)',1);
number(mat,4,'shellDensity','壳体密度 (kg/m³)',1);
number(mat,5,'longitudinalSpeed','壳体纵波速度 (m/s)',1);
number(mat,6,'shearSpeed','壳体横波速度 (m/s)',1);
number(mat,7,'cavitySpeed','内腔声速 (m/s)',1);
number(mat,8,'cavityDensity','内腔密度 (kg/m³)',1);
number(mat,9,'extraOrders','附加模态阶数',1);
button = uibutton(mat,'Text','Marston 软球 · 扩展周期图','FontName',font, ...
    'Tag','marstonExample','ButtonPushedFcn',@marstonExample);
button.Layout.Row = 10;
button.Layout.Column = [1 2];
button = uibutton(mat,'Text','载入 4–20 kHz 宽带钢壳','FontName',font, ...
    'Tag','steelExample','ButtonPushedFcn',@steelExample);
button.Layout.Row = 11;
button.Layout.Column = [1 2];
mat.RowHeight{12} = 42;
modelGuide = uilabel(mat,'FontName',font,'FontColor',muted,'WordWrap','on');
modelGuide.Layout.Row = 12;
modelGuide.Layout.Column = [1 2];
button = uibutton(mat,'Text','载入钢壳幅值梳齿算例','FontName',font, ...
    'Tag','amplitudeExample','ButtonPushedFcn',@amplitudeExample);
button.Layout.Row = 14;
button.Layout.Column = [1 2];

teeth = paramGrid(uitab(inputs,'Title','梳齿检测'),7);
number(teeth,1,'baselineHz','去趋势窗口 (Hz)',1);
number(teeth,2,'prominenceDB','最小峰谷显著度 (dB)',1);
number(teeth,3,'spacingHz','同类齿最小间距 (Hz)',1);
number(teeth,4,'toleranceHz','前后向匹配容差 (Hz)',1);
info = uilabel(teeth,'Text',sprintf(['峰与峰、谷与谷分别匹配。\n' ...
    '以至少 4 齿且齿距 CV ≤ 0.25 标记规则梳齿。\n' ...
    '循环移频基线用于估计偶然重合。']), ...
    'FontName',font,'FontColor',muted,'WordWrap','on');
info.Layout.Row = [5 7];
info.Layout.Column = [1 2];

runBtn = uibutton(side,'Text','运行仿真与工况对照','FontColor',[1 1 1], ...
    'BackgroundColor',blue,'FontWeight','bold','FontName',font,'ButtonPushedFcn',@runSimulation);
runBtn.Tag = 'runSimulation';
exportBtn = uibutton(side,'Text','导出 MAT / CSV 与谱图','FontName',font, ...
    'ButtonPushedFcn',@exportResults,'Enable','off');
exportBtn.Tag = 'exportResults';
uibutton(side,'Text','一键恢复默认 · Marston 图 2','FontName',font, ...
    'Tag','resetDefaults','ButtonPushedFcn',@resetDefaults);
status = uilabel(side,'FontName',font,'FontColor',muted,'WordWrap','on','VerticalAlignment','top');

tabgroup = uitabgroup(root);
tabgroup.Layout.Row = 2;
tabgroup.Layout.Column = 2;
scatterTab = uitab(tabgroup,'Title','前后向频谱');
matchTab = uitab(tabgroup,'Title','梳齿匹配');
channelTab = uitab(tabgroup,'Title','接收信道');
waveTab = uitab(tabgroup,'Title','时频 / 波形');
angleTab = uitab(tabgroup,'Title','角度 / LFM 散射谱');
caseTab = uitab(tabgroup,'Title','遮挡工况对照');
optTab = uitab(tabgroup,'Title','Marston 基准 / 光学定理','Tag','marstonTab');

layout = page(scatterTab,{'1x','1x',149},2);
axForward = plotAxes(layout,1,1);
axBack = plotAxes(layout,1,2);
axComb = plotAxes(layout,2,1);
axRxFar = plotAxes(layout,2,2);
combTable = uitable(layout,'FontName',font,'ColumnName', ...
    {'独立检测曲线','峰数','峰齿距 Hz','峰 CV','谷数','谷齿距 Hz','谷 CV','规则梳齿'}, ...
    'ColumnWidth',{134,55,77,62,55,77,62,95},'RowName',[]);
combTable.Layout.Row = 3;
combTable.Layout.Column = [1 2];
layout = page(matchTab,{'1x','1x',191},1);
axScatterMatch = plotAxes(layout,1,1);
axChannelMatch = plotAxes(layout,2,1);
matchTable = uitable(layout,'FontName',font,'RowName',[],'ColumnName', ...
    {'预测目标','齿型','背向数','前向数','匹配数','精确率','召回率','F1','偏差中位数 Hz','移频 P95'}, ...
    'ColumnWidth',{132,50,60,60,60,60,60,60,100,85});
layout = page(channelTab,{'1x','1x'},2);
axChannel = plotAxes(layout,1,1);
axDelay = plotAxes(layout,1,2);
axImpulse = plotAxes(layout,2,1);
axCover = plotAxes(layout,2,2);
layout = page(waveTab,{'1x','1x'},2);
axTx = plotAxes(layout,1,1);
axRx = plotAxes(layout,1,2);
axWave = plotAxes(layout,2,[1 2]);
layout = page(caseTab,{28,'1x','1x',165},2);
caseInfo = uilabel(layout,'FontName',font,'FontColor',muted,'WordWrap','on');
caseInfo.Layout.Column = [1 2];
axGeometry = plotAxes(layout,2,1);
axFresnel3D = plotAxes(layout,2,2);
axCases = plotAxes(layout,3,[1 2]);
caseTable = uitable(layout,'FontName',font,'RowName',[],'ColumnName', ...
    {'工况','z (m)','覆盖 %','视线','散射角 °','散射峰 F1','散射谷 F1','总场谷 F1','总谷移频 P95'}, ...
    'ColumnWidth',{105,65,63,110,65,85,85,85,105});
caseTable.Layout.Row = 4;
caseTable.Layout.Column = [1 2];
layout = page(optTab,{'1.35x','1x',64},2);
axOptB = plotAxes(layout,1,[1 2]);
axOptZoom = plotAxes(layout,2,1);
axOptF = plotAxes(layout,2,2);
optInfo = uilabel(layout,'FontName',font,'FontColor',muted,'WordWrap','on');
optInfo.Layout.Row = 3;
optInfo.Layout.Column = [1 2];

layout = page(angleTab,{29,49,'1x'},1);
angleInfo = uilabel(layout,'FontName',font,'FontColor',muted);
angleSlider = uislider(layout,'Limits',[0 90],'MajorTicks',0:15:90, ...
    'Tag','scatterAngleSlider','Enable','off','ValueChangingFcn',@angleChanged, ...
    'ValueChangedFcn',@angleChanged);
axAngle = plotAxes(layout,3,1);
angleLines = [];

panels = {axForward,axBack,axComb,axRxFar,axScatterMatch,axChannelMatch,axChannel,axDelay, ...
    axImpulse,axCover,axTx,axRx,axWave,axGeometry,axFresnel3D,axCases,axOptF,axOptB,axOptZoom,axAngle};
setappdata(fig,'SpectrumAxes',panels);
setappdata(fig,'ParameterFields',fields);
updateCaseGuide();
updateModelControls();
tabgroup.SelectedTab = optTab;
runSimulation();

    function grid = paramGrid(parent,rows)
        grid = uigridlayout(parent,[rows 2],'ColumnWidth',{'1x',98}, ...
            'RowHeight',repmat({27},1,rows),'Padding',[8 8 8 8], ...
            'RowSpacing',3,'ColumnSpacing',5,'Scrollable','on');
    end

    function number(parent,row,key,label,factor)
        item = uilabel(parent,'Text',label,'FontName',font,'FontColor',ink);
        item.Layout.Row = row;
        item.Layout.Column = 1;
        edit = uieditfield(parent,'numeric','Value',defaults.(key)*factor, ...
            'FontName',font,'ValueChangedFcn',@fieldEdited,'Tag',key);
        if ismember(key,{'x','z','fMin','fMax'})
            edit.ValueDisplayFormat = '%.4f';
        end
        edit.Layout.Row = row;
        edit.Layout.Column = 2;
        fields.(key) = struct('edit',edit,'factor',factor);
    end

    function grid = page(parent,rows,columns)
        grid = uigridlayout(parent,[numel(rows),columns],'RowHeight',rows, ...
            'ColumnWidth',repmat({'1x'},1,columns),'Padding',[6 5 6 5]);
    end

    function ax = plotAxes(parent,row,col)
        ax = uiaxes(parent,'FontName',font,'FontSize',11,'Box','on', ...
            'ColorOrder',pal,'XColor',ink,'YColor',ink,'Interactions', ...
            [zoomInteraction panInteraction dataTipInteraction]);
        ax.Layout.Row = row;
        ax.Layout.Column = col;
        ax.Toolbar.Visible = 'off';
    end

    function p = readParams()
        p = defaults;
        names = fieldnames(fields);
        for k = 1:numel(names)
            entry = fields.(names{k});
            p.(names{k}) = entry.edit.Value/entry.factor;
        end
        p.model = string(model.Value);
        p.shape = string(shape.Value);
    end

    function setParams(p,caseName)
        names = fieldnames(fields);
        for k = 1:numel(names)
            entry = fields.(names{k});
            entry.edit.Value = p.(names{k})*entry.factor;
        end
        model.Value = char(p.model);
        shape.Value = char(p.shape);
        preset.Value = caseName;
        updateModelControls();
        updateCaseGuide();
        pending();
    end

    function fieldEdited(source,~)
        if ismember(source.Tag,{'x','z','range','diameter','fMin','fMax','waterSpeed'})
            preset.Value = 'custom';
            updateCaseGuide();
        end
        pending();
    end

    function modelEdited(~,~)
        updateModelControls();
        pending();
    end

    function pending(~,~)
        status.Text = '参数已修改。运行仿真后更新结果。';
        exportBtn.Enable = 'off';
        angleSlider.Enable = 'off';
    end

    function resetDefaults(~,~)
        setParams(defaults,'center');
        inputs.SelectedTab = geom.Parent;
        tabgroup.SelectedTab = optTab;
        runSimulation();
    end

    function marstonExample(~,~)
        setParams(uwcDefaults("marston-wide"),'center');
        tabgroup.SelectedTab = optTab;
        runSimulation();
    end

    function amplitudeExample(~,~)
        setParams(uwcDefaults("comb"),'custom');
        tabgroup.SelectedTab = scatterTab;
        runSimulation();
    end

    function steelExample(~,~)
        setParams(uwcDefaults("steel"),'custom');
        tabgroup.SelectedTab = scatterTab;
        runSimulation();
    end

    function updateModelControls()
        tags = {'thickness','shellDensity','longitudinalSpeed','shearSpeed','cavitySpeed','cavityDensity'};
        elastic = strcmp(model.Value,'elastic');
        enable = {'off','on'};
        for k = 1:numel(tags)
            fields.(tags{k}).edit.Enable = enable{1+elastic};
        end
        if strcmp(shape.Value,'cylinder')
            modelGuide.Text = '无限长圆柱 · 法向入射 · 二维线声源';
            return
        end
        switch model.Value
            case 'soft'
                modelGuide.Text = '理想软球 · 表面总声压为零。壁厚和壳体、内腔参数停用。';
            case 'rigid'
                modelGuide.Text = '刚性边界采用外表面零法向速度边界。';
            case 'elastic'
                modelGuide.Text = '弹性空心壳启用壁厚、壳体和内腔参数。';
        end
    end

    function updateCaseGuide()
        switch preset.Value
            case 'custom'
                caseGuide.Text = '使用输入的 x 和 z。';
            case 'center'
                caseGuide.Text = '收发中点 · x = 0 m，z = 0 m。';
            case 'full'
                caseGuide.Text = '中心频率处球体投影与第一菲涅耳圆内切。';
            case 'tangent'
                caseGuide.Text = '球体与 Tx–Rx 视线相切。';
            case 'partial'
                caseGuide.Text = '中心频率处第一菲涅耳区部分覆盖。';
            case 'clear'
                caseGuide.Text = '中心频率处球体投影与第一菲涅耳圆外切。';
        end
    end

    function applyPreset(~,~)
        updateCaseGuide();
        if strcmp(preset.Value,'custom')
            return
        end
        if strcmp(preset.Value,'center')
            fields.x.edit.Value = 0;
            fields.z.edit.Value = 0;
            pending();
            return
        end
        p = readParams();
        if p.diameter <= 0 || p.range <= 0 || abs(p.x) >= p.range/2 || ...
                p.waterSpeed <= 0 || p.fMin <= 0 || p.fMax <= p.fMin
            rejectPreset('请先设置有效的外径、收发间距、沿程偏移、声速和频带。');
            return
        end
        zSet = caseOffsets(p);
        ids = {'partial','full','tangent','center','clear'};
        k = find(strcmp(preset.Value,ids),1);
        if k == 2 && ~isfinite(zSet(k))
            rejectPreset('中心频率的第一菲涅耳区半径大于球半径，无法全覆盖。');
            return
        end
        fields.z.edit.Value = zSet(k);
        pending();
    end

    function rejectPreset(message)
        preset.Value = 'custom';
        updateCaseGuide();
        if strcmp(visibility,'on')
            uialert(fig,message,'无法设定工况');
        end
    end

    function runSimulation(~,~)
        runBtn.Enable = 'off';
        exportBtn.Enable = 'off';
        status.Text = '正在求解球壳模态与有限距离声场…';
        drawnow limitrate
        cleanup = onCleanup(@() enableRun(runBtn));
        try
            p = readParams();
            a = p.diameter/2;
            z = caseOffsets(p);
            names = ["部分覆盖","恰好全覆盖","视线擦切","球心在视线上","无覆盖"];
            if p.x == 0
                names(4) = "球心居中";
            end
            outside = hypot(p.range/2+p.x,z)>a & hypot(p.range/2-p.x,z)>a;
            keep = outside & isfinite(z) & abs(z-p.z)>1e-10;
            z = [p.z,z(keep)];
            names = ["当前设置",names(keep)];
            data = uwcSimulate(p,z);
            data.caseNames = names;
            render(data);
            last = data;
            refreshAngle(angleSlider.Value);
            angleSlider.Enable = 'on';
            setappdata(fig,'SimulationResult',data);
            setappdata(fig,'SimulationError',[]);
            exportBtn.Enable = 'on';
            g = data.links(1).geometry;
            status.Text = sprintf('中心频率 %.2f kHz · %s %.1f%%\n%s · θ = %.2f°\n到达基准 %.3f ms · 步进 %.2f Hz', ...
                g.f0/1000,g.state,100*g.coverage0,g.ray,g.theta, ...
                1000*g.Rtr/p.waterSpeed,data.frequency(2)-data.frequency(1));
            if max([data.links.pointTail])>1e-4 || data.diagnostics.poorSystems>0 || ...
                    data.waveform.wrappedFraction>0.01
                status.Text = status.Text+newline+"请查看数值诊断。";
            end
        catch failure
            setappdata(fig,'SimulationError',failure);
            status.Text = '本次求解失败。请检查输入参数。';
            if strcmp(visibility,'on')
                uialert(fig,failure.message,'仿真参数或数值错误','Icon','error');
            end
        end
    end

    function render(d)
        for k = 1:numel(panels)
            cla(panels{k},'reset');
            panels{k}.FontName = font;
            panels{k}.FontSize = 11;
            panels{k}.ColorOrder = pal;
            panels{k}.Box = 'on';
            panels{k}.Interactions = [zoomInteraction panInteraction dataTipInteraction];
            panels{k}.Toolbar.Visible = 'off';
            grid(panels{k},'on');
            hold(panels{k},'on');
        end
        angleLines = [plot(axAngle,NaN,NaN,'Color',blue,'LineWidth',curveWidth), ...
            plot(axAngle,NaN,NaN,'--','Color',muted,'LineWidth',1.2)];
        showLegend(axAngle,{'Rx 散射 LFM','发射 LFM 参考'});
        labels(axAngle,'有限距离散射分量 · LFM 功率谱密度','频率 (kHz)','相对功率谱密度 (dB/Hz)');
        f = d.frequency/1000;
        p = d.parameters;
        q = d.links(1);
        g = q.geometry;
        w = d.waveform;
        plotAmplitude(axForward,f,q.spectra(1),blue,'前向 0°');
        plotAmplitude(axBack,f,q.spectra(2),amber,'背向 180°');
        if g.z == 0
            rxName = 'Rx 方位 0° · 与前向同幅值';
        else
            rxName = sprintf('Rx 方位 %.2f°',g.theta);
        end
        plotAmplitude(axRxFar,f,q.spectra(3),green,rxName);
        hold(axComb,'on');
        names = {'前向 0°','背向 180°'};
        for k = 1:2
            a = q.spectra(k);
            plot(axComb,f,a.residual,'Color',pal(k,:),'LineWidth',curveWidth,'DisplayName',names{k});
            plot(axComb,f(a.peaks),a.residual(a.peaks),'^','Color',pal(k,:),'MarkerSize',4,'HandleVisibility','off');
            plot(axComb,f(a.dips),a.residual(a.dips),'v','Color',pal(k,:),'MarkerSize',4,'HandleVisibility','off');
        end
        hold(axComb,'off');
        xlim(axComb,f([1,end]));
        showLegend(axComb);
        labels(axComb,'前后向去趋势幅值 · 峰 △ / 谷 ▽','频率 (kHz)','相对局部中位数 (dB)');
        spectraNames = {'前向 0°','背向 180°','Rx 方位远场','Rx 有限距离散射','Rx 总信道'};
        rows = cell(5,8);
        for k = 1:5
            a = q.spectra(k);
            flags = ["—","峰","谷","峰及谷"];
            rows(k,:) = {spectraNames{k},numel(a.peaks),round(a.peakSpacing,1),round(a.peakCV,3), ...
                numel(a.dips),round(a.dipSpacing,1),round(a.dipCV,3),char(flags(1+a.peakRegular+2*a.dipRegular))};
        end
        combTable.Data = rows;
        showMatches(axScatterMatch,f,q.spectra(2),q.spectra(4),q.compare(3), ...
            sprintf('背向梳齿 → Rx 有限距离散射 · 容差 ±%.0f Hz',p.toleranceHz));
        showMatches(axChannelMatch,f,q.spectra(2),q.spectra(5),q.compare(4), ...
            sprintf('背向梳齿 → Rx 总信道 · 容差 ±%.0f Hz',p.toleranceHz));
        targets = {'前向 0°','Rx 方位远场','Rx 有限距离散射','Rx 总信道'};
        rows = cell(8,10);
        for k = 1:4
            rows(2*k-1,:) = matchRow(targets{k},'峰',q.compare(k).peaks);
            rows(2*k,:) = matchRow(targets{k},'谷',q.compare(k).dips);
        end
        matchTable.Data = rows;

        plot(axChannel,f,[q.insertionDB,q.spectra(4).level,zeros(size(f))],'LineWidth',curveWidth);
        showLegend(axChannel,{'Rx 总场','Rx 散射场','自由场基准'});
        labels(axChannel,'有限距离接收频响','频率 (kHz)','相对自由场幅值 (dB)');
        plot(axDelay,f,1000*w.groupDelay,'Color',blue,'LineWidth',curveWidth);
        labels(axDelay,'总场相对群时延','频率 (kHz)','群时延 (ms)');
        gateScale = max(abs(w.h0));
        plot(axImpulse,1000*w.t,abs([w.h,w.hs,w.h0])/gateScale,'LineWidth',curveWidth);
        viewTime = min(max(w.pulseSeconds*0.55,12/(p.fMax-p.fMin)),max(w.t));
        xlim(axImpulse,1000*[-viewTime/4 viewTime]);
        xline(axImpulse,-1000*w.gateHalfWidth,':','HandleVisibility','off');
        xline(axImpulse,1000*w.gateHalfWidth,':','HandleVisibility','off');
        showLegend(axImpulse,{'总场','散射场','自由场'});
        labels(axImpulse,sprintf('带限冲激响应 · 早到门内能量 %+.1f dB',w.earlyEnergyDB), ...
            '相对 Rtr/c 的时间 (ms)','幅值 / 自由场峰值');
        plot(axCover,f,100*g.coverage,'Color',green,'LineWidth',curveWidth);
        ylim(axCover,[0 103]);
        xline(axCover,g.f0/1000,':');
        labels(axCover,'第一菲涅耳区投影覆盖率','频率 (kHz)','覆盖率 (%)');

        showSpec(axTx,w,w.specTx,'发射 LFM · 自由场基准');
        showSpec(axRx,w,w.specRx,'接收 LFM · 总信道');
        plot(axWave,w.t*1000,real([w.x,w.y]),'LineWidth',curveWidth);
        xlim(axWave,1000*[w.specT(1),w.specT(end)]);
        showLegend(axWave,{'自由场基准','总场接收'});
        labels(axWave,'复基带波形的实部','相对时间 (ms)','幅值');

        drawGeometry(g,p);
        caseInfo.Text = sprintf('Rtr = %.3f m     Rt = %.3f m     Rr = %.3f m     Rt+Rr−Rtr = %.4f m     rF(fc) = %.3f m', ...
            g.Rtr,g.Rt,g.Rr,g.excessTime*p.waterSpeed,g.r0);
        levels = [d.links.insertionDB];
        plot(axCases,f,levels,'LineWidth',curveWidth);
        showLegend(axCases,cellstr(d.caseNames));
        labels(axCases,'同一球壳在不同垂向偏移下的总信道','频率 (kHz)','相对自由场幅值 (dB)');
        data = cell(numel(d.links),9);
        for k = 1:numel(d.links)
            qk = d.links(k);
            gk = qk.geometry;
            data(k,:) = {char(d.caseNames(k)),round(gk.z,4),round(gk.coverage0*100,2),char(gk.ray), ...
                round(gk.theta,2),round(qk.compare(3).peaks.f1,3),round(qk.compare(3).dips.f1,3), ...
                round(qk.compare(4).dips.f1,3),round(qk.compare(4).dips.shiftP95F1,3)};
        end
        caseTable.Data = data;

        drawOptical(d);
        diag = d.diagnostics;
        optInfo.Text = sprintf(['光学积分相对误差 前向 %.2g / 背向 %.2g    |Sₙ| 偏差 %.2g    ' ...
            '末 4 阶权重占比 远场 %.2g / 链路 %.2g\n病态有效模态 %d    CIR 窗尾能量 %.2g%%'], ...
            diag.opticalForward,diag.opticalBack,diag.unitarity,diag.farTail, ...
            max([d.links.pointTail]),diag.poorSystems,100*w.wrappedFraction);
    end

    function plotAmplitude(ax,f,s,color,heading)
        plot(ax,f,s.level,'Color',color,'LineWidth',curveWidth);
        plot(ax,f(s.peaks),s.level(s.peaks),'^','Color',color, ...
            'MarkerSize',5,'MarkerFaceColor',color,'HandleVisibility','off');
        plot(ax,f(s.dips),s.level(s.dips),'v','Color',color, ...
            'MarkerSize',5,'HandleVisibility','off');
        if s.peakRegular
            heading = sprintf('%s · %d 个规则峰 · 齿距 %.1f Hz',heading,numel(s.peaks),s.peakSpacing);
        end
        xlim(ax,f([1,end]));
        units = '20 log₁₀ |A / 1 m| (dB)';
        if strcmp(shape.Value,'cylinder')
            units = '20 log₁₀ |A / √m| (dB)';
        end
        labels(ax,heading,'频率 (kHz)',units);
    end

    function drawOptical(d)
        p = d.parameters;
        if p.shape == "cylinder"
            plot(axOptB,d.ka,imag(d.A180),'LineWidth',curveWidth);
            plot(axOptB,d.ka,real(d.opticalBack),'--','LineWidth',curveWidth);
            showLegend(axOptB,{'背向分波','二维余弦正交校验'});
            labels(axOptB,'圆柱二维背向校验','ka','Im A (√m)');
            plot(axOptF,d.ka,d.crossSection,'LineWidth',curveWidth);
            labels(axOptF,'圆柱总散射宽度','ka','散射宽度 (m)');
            title(axOptZoom,'Marston 图 2 · 三维软球基准');
            return
        end
        scale = 4/p.diameter;
        kA = d.ka;
        pick = unique(round(linspace(1,numel(kA),35)));
        plot(axOptF,kA,scale*imag(d.A0),'Color',blue,'LineWidth',curveWidth,'DisplayName','分波级数');
        plot(axOptF,kA(pick),scale*d.opticalForward(pick),'o','Color',amber, ...
            'LineWidth',1.6,'MarkerSize',5,'DisplayName','前向光学定理积分');
        showLegend(axOptF);
        xlim(axOptF,kA([1,end]));
        labels(axOptF,'前向虚部与总散射截面','ka','Im f(0°)');

        soft = string(p.model) == "soft";
        plotBack(axOptB,1:numel(kA),pick,d,soft,scale);
        xlim(axOptB,kA([1,end]));
        overview = '背向散射虚部 · 分波与补角积分';
        if soft
            periodHz = p.waterSpeed/p.diameter;
            overview = sprintf('零声压边界背向虚部 · Δka ≈ π · Δf ≈ %.1f Hz',periodHz);
        end
        labels(axOptB,overview,'ka','Im f(180°)');

        bounds = [30,32.5];
        values = find(kA>=bounds(1)-1e-9 & kA<=bounds(2)+1e-9);
        if soft && numel(values)>=2
            for boundary = bounds
                if boundary>kA(1) && boundary<kA(end)
                    xline(axOptB,boundary,':','Color',muted,'LineWidth',1.15,'HandleVisibility','off');
                end
            end
            % Include the bordering samples so a nonaligned sweep reaches each zoom edge.
            traces = max(1,values(1)-1):min(numel(kA),values(end)+1);
            marks = values(unique(round(linspace(1,numel(values),11))));
            plotBack(axOptZoom,traces,marks,d,true,scale);
            xlim(axOptZoom,bounds);
            labels(axOptZoom,'Marston 图 2 对照 · ka 30–32.5','ka','Im f(180°)');
        else
            axis(axOptZoom,'off');
            title(axOptZoom,'Marston 图 2 对照','FontWeight','normal');
            text(axOptZoom,0.5,0.5,{'使用零声压边界并扫过 ka = 30–32.5。', ...
                '点击「一键恢复默认 · Marston 图 2」加载。'},'Units','normalized', ...
                'HorizontalAlignment','center','FontName',font,'FontSize',11,'Color',muted);
        end
    end

    function plotBack(ax,traces,marks,d,soft,scale)
        plot(ax,d.ka(traces),scale*imag(d.A180(traces)),'Color',blue, ...
            'LineWidth',curveWidth,'DisplayName','分波级数');
        plot(ax,d.ka(marks),scale*real(d.opticalBack(marks)),'o','Color',amber, ...
            'LineWidth',1.6,'MarkerSize',5,'DisplayName','Marston 式 (18)');
        if soft
            plot(ax,d.ka(traces),imag(-exp(-2i*d.ka(traces))),'--','Color',green, ...
                'LineWidth',curveWidth,'DisplayName','镜面反射近似');
        end
        showLegend(ax);
    end

    function showSpec(ax,w,z,name)
        imagesc(ax,1000*w.specT,w.specF/1000,z);
        ax.YDir = 'normal';
        clim(ax,[-55 max(0,max(w.specRx,[],'all'))]);
        colormap(ax,turbo(256));
        bar = colorbar(ax);
        bar.Label.String = '相对发射峰值 (dB)';
        labels(ax,name,'相对时间 (ms)','频率 (kHz)');
    end

    function showMatches(ax,f,back,target,c,name)
        hold(ax,'on');
        plot(ax,f,back.residual,'Color',amber,'LineWidth',curveWidth,'DisplayName','背向去趋势');
        plot(ax,f,target.residual,'Color',blue,'LineWidth',curveWidth,'DisplayName','目标去趋势');
        for k = 1:2
            forms = {'^','v'};
            sets = {c.peaks.pairs,c.dips.pairs};
            captions = {'匹配峰','匹配谷'};
            matchedX = sets{k}(:,2)/1000;
            plot(ax,matchedX,interp1(f,target.residual,matchedX),forms{k}, ...
                'MarkerFaceColor',green,'Color',green,'DisplayName',captions{k});
        end
        hold(ax,'off');
        showLegend(ax);
        labels(ax,name,'频率 (kHz)','相对局部中位数 (dB)');
    end

    function row = matchRow(name,tooth,m)
        row = {name,tooth,m.backCount,m.forwardCount,size(m.pairs,1), ...
            round(m.precision,3),round(m.recall,3),round(m.f1,3), ...
            round(m.medianErrorHz,1),round(m.shiftP95F1,3)};
    end

    function drawGeometry(g,p)
        ang = linspace(0,2*pi,240);
        hold(axGeometry,'on');
        plot(axGeometry,[-g.Rtr/2,g.Rtr/2],[0,0],'--','Color',muted);
        plot(axGeometry,[-g.Rtr/2,g.x,g.Rtr/2],[0,g.z,0],':','Color',blue,'LineWidth',1.1);
        patch(axGeometry,g.x+g.a*cos(ang),g.z+g.a*sin(ang),blue, ...
            'FaceAlpha',0.18,'EdgeColor',blue,'LineWidth',1.5);
        if string(p.model) == "elastic"
            patch(axGeometry,g.x+g.b*cos(ang),g.z+g.b*sin(ang),[1 1 1],'EdgeColor',blue);
        end
        plot(axGeometry,[-g.Rtr/2,g.Rtr/2],[0,0],'o','Color',ink,'MarkerFaceColor',ink);
        plot(axGeometry,g.x,g.z,'+','Color',ink);
        text(axGeometry,-g.Rtr/2,0,'  Tx','FontName',font,'VerticalAlignment','bottom');
        text(axGeometry,g.Rtr/2,0,'  Rx','FontName',font,'VerticalAlignment','bottom');
        hold(axGeometry,'off');
        axis(axGeometry,'equal');
        labels(axGeometry,'Tx–目标中心–Rx 纵剖面','沿程 x (m)','垂向 z (m)');
        drawFresnel3D(g,p.waterSpeed,ang);
    end

    function drawFresnel3D(g,c,ang)
        ax = axFresnel3D;
        focus = g.Rtr/2;
        delta = c/(4*g.f0);
        major = focus+delta;
        minor = sqrt(delta*(2*focus+delta));
        [X,Y,Z] = sphere(48);
        hold(ax,'on');
        surf(ax,major*X,minor*Y,minor*Z,'FaceColor',green,'EdgeColor','none', ...
            'FaceAlpha',0.16,'HandleVisibility','off','Tag','fresnelEllipsoid');
        % Meridians retain the ellipsoid outline when the view is rotated.
        for angle = [0 45 90 135]
            plot3(ax,major*cos(ang),minor*sind(angle)*sin(ang),minor*cosd(angle)*sin(ang), ...
                'Color',green,'LineWidth',0.9,'HandleVisibility','off');
        end
        if g.cylinder
            extent = 1.5*max(minor,g.a);
            [cx,cy] = meshgrid(g.x+g.a*cos(ang),[-extent extent]);
            cz = repmat(g.z+g.a*sin(ang),2,1);
            targetName = '无限长柱体（局部显示）';
        else
            cx = g.x+g.a*X;
            cy = g.a*Y;
            cz = g.z+g.a*Z;
            targetName = '球体外表面';
        end
        surf(ax,cx,cy,cz,'FaceColor',blue,'EdgeColor','none','FaceAlpha',0.36, ...
            'HandleVisibility','off');
        plot3(ax,g.x+zeros(size(ang)),g.r0*cos(ang),g.r0*sin(ang), ...
            '--','Color',amber,'LineWidth',1.8,'Tag','coverageSection','HandleVisibility','off');
        plot3(ax,[-focus focus],[0 0],[0 0],':o','Color',ink, ...
            'MarkerFaceColor',ink,'LineWidth',1.3,'HandleVisibility','off');
        text(ax,-focus,0,0,' Tx','FontName',font,'VerticalAlignment','bottom');
        text(ax,focus,0,0,' Rx','FontName',font,'VerticalAlignment','bottom');
        plot3(ax,g.x,0,g.z,'+','Color',blue,'MarkerSize',8,'HandleVisibility','off');
        plot3(ax,NaN,NaN,NaN,'-','Color',green,'LineWidth',2,'DisplayName','第一菲涅耳椭球');
        plot3(ax,NaN,NaN,NaN,'-','Color',blue,'LineWidth',2,'DisplayName',targetName);
        plot3(ax,NaN,NaN,NaN,'--','Color',amber,'LineWidth',2,'DisplayName','覆盖率截面（近轴）');
        hold(ax,'off');
        axis(ax,'equal');
        axis(ax,'padded');
        view(ax,32,22);
        ax.Interactions = rotateInteraction;
        showLegend(ax);
        labels(ax,sprintf('中心频率 %.2f kHz · 截面覆盖 %.1f%%',g.f0/1000,100*g.coverage0), ...
            '沿程 x (m)','横向 y (m)');
        zlabel(ax,'垂向 z (m)');
    end

    function angleChanged(~,event)
        refreshAngle(event.Value);
    end

    function refreshAngle(theta)
        s = uwcAngleSpectrum(last,theta);
        last.angleSpectrum = s;
        g = last.links(1).geometry;
        angleInfo.Text = sprintf('散射角 %.1f°    Rt %.3f m    Rr %.3f m    Tx–Rx %.3f m', ...
            theta,g.Rt,g.Rr,s.range);
        frequency = s.frequency/1e3;
        angleLines(1).XData = frequency;
        peak = 10*log10(max(max(s.txPSD),realmin));
        floorPSD = max(s.txPSD)*1e-8+realmin;
        rxLevel = 10*log10(max(s.rxPSD,floorPSD));
        angleLines(1).YData = rxLevel;
        angleLines(2).XData = frequency;
        angleLines(2).YData = 10*log10(max(s.txPSD,floorPSD));
        xlim(axAngle,[frequency(1),frequency(end)]);
        ylim(axAngle,[peak-80,max(peak+5,max(rxLevel)+3)]);
    end

    function exportResults(~,~)
        parent = uigetdir(pwd,'选择仿真结果导出目录');
        if isequal(parent,0)
            return
        end
        try
            folder = uwcExport(last,parent,panels);
            status.Text = "已导出到 "+string(folder);
        catch failure
            uialert(fig,failure.message,'导出失败','Icon','error');
        end
    end

    function showLegend(ax,varargin)
        key = legend(ax,varargin{:},'Location','best','FontName',font,'FontSize',11);
        if isprop(key,'ItemTokenSize')
            key.ItemTokenSize = [36 15];
        end
    end
end

function z = caseOffsets(p)
a = p.diameter/2;
product = (p.range/2+p.x)*(p.range/2-p.x)/p.range;
rF = sqrt(max(0,p.waterSpeed*product/mean([p.fMin,p.fMax])));
clearance = a-rF;
if clearance < -1e-9*max([a,rF,1])
    clearance = NaN;
elseif clearance < 0
    clearance = 0;
end
direction = 1-2*(p.z<0);
z = direction*[max(a/2,a-rF/2),clearance,a,0,a+rF];
end

function labels(ax,name,x,y)
title(ax,name,'FontWeight','normal','Interpreter','none');
xlabel(ax,x,'Interpreter','none');
ylabel(ax,y,'Interpreter','none');
end

function enableRun(button)
if isvalid(button)
    button.Enable = 'on';
end
end
