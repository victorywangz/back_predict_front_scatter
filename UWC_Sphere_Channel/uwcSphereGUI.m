function fig = uwcSphereGUI(visibility)
%UWCSPHEREGUI Launch the underwater spherical-shell channel workbench.
if nargin == 0
    visibility = 'on';
end
screen = get(groot,'ScreenSize');
width = min(1450,screen(3)-60);
height = min(870,screen(4)-85);
fig = uifigure('Name','球壳遮挡水声信道仿真', ...
    'Position',[max(15,(screen(3)-width)/2),max(30,(screen(4)-height)/2),width,height], ...
    'Color',[0.95 0.97 0.98],'Visible',visibility);

ink = [0.09 0.17 0.25];
muted = [0.32 0.40 0.48];
blue = [0.07 0.32 0.65];
amber = [0.77 0.29 0.08];
green = [0.02 0.48 0.37];
purple = [0.47 0.24 0.62];
pal = [blue;amber;green;purple;ink;0.05 0.56 0.72];
font = 'Microsoft YaHei';
last = [];
defaults = uwcDefaults();
fields = struct();

root = uigridlayout(fig,[2 2],'RowHeight',{60,'1x'}, ...
    'ColumnWidth',{305,'1x'},'Padding',[10 10 10 10]);
header = uigridlayout(root,[2 1],'RowHeight',{30,18}, ...
    'Padding',[14 4 12 4],'RowSpacing',2,'BackgroundColor',[0.075 0.14 0.22]);
header.Layout.Column = [1 2];
titleLabel = uilabel(header,'Text','球壳遮挡水声信道仿真','FontSize',22, ...
    'FontWeight','bold','FontColor',[1 1 1],'FontName',font);
titleLabel.Layout.Row = 1;
uilabel(header,'Text','有限距离点源 · 弹性空心球 · 前后向梳齿对照', ...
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
preset = uidropdown(geom,'Items',{'部分覆盖','恰好全覆盖','视线擦切','球心居中','无覆盖'}, ...
    'FontName',font);
preset.Layout.Row = 10;
preset.Layout.Column = [1 2];
button = uibutton(geom,'Text','设定上方遮挡工况','FontName',font,'ButtonPushedFcn',@applyPreset);
button.Layout.Row = 11;
button.Layout.Column = [1 2];

mat = paramGrid(uitab(inputs,'Title','介质 / 模型'),10);
model = uidropdown(mat,'Items',{'弹性空心球','刚性球','理想软球'}, ...
    'ItemsData',{'elastic','rigid','soft'},'FontName',font,'ValueChangedFcn',@pending);
model.Layout.Column = [1 2];
number(mat,2,'waterSpeed','水中声速 (m/s)',1);
number(mat,3,'waterDensity','水密度 (kg/m³)',1);
number(mat,4,'shellDensity','壳体密度 (kg/m³)',1);
number(mat,5,'longitudinalSpeed','壳体纵波速度 (m/s)',1);
number(mat,6,'shearSpeed','壳体横波速度 (m/s)',1);
number(mat,7,'cavitySpeed','内腔声速 (m/s)',1);
number(mat,8,'cavityDensity','内腔密度 (kg/m³)',1);
number(mat,9,'extraOrders','附加模态阶数',1);
button = uibutton(mat,'Text','载入 Marston 软球基准','FontName',font,'ButtonPushedFcn',@softBenchmark);
button.Layout.Row = 10;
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
uibutton(side,'Text','恢复钢壳示例','FontName',font,'ButtonPushedFcn',@resetDefaults);
status = uilabel(side,'FontName',font,'FontColor',muted,'WordWrap','on','VerticalAlignment','top');

tabgroup = uitabgroup(root);
tabgroup.Layout.Row = 2;
tabgroup.Layout.Column = 2;
scatterTab = uitab(tabgroup,'Title','前后向频谱');
matchTab = uitab(tabgroup,'Title','梳齿匹配');
channelTab = uitab(tabgroup,'Title','接收信道');
waveTab = uitab(tabgroup,'Title','时频 / 波形');
caseTab = uitab(tabgroup,'Title','遮挡工况对照');
optTab = uitab(tabgroup,'Title','光学定理');

layout = page(scatterTab,{'1x','1x',149},1);
axScatter = plotAxes(layout,1,1);
axComb = plotAxes(layout,2,1);
combTable = uitable(layout,'FontName',font,'ColumnName', ...
    {'独立检测曲线','峰数','峰齿距 Hz','峰 CV','谷数','谷齿距 Hz','谷 CV','规则梳齿'}, ...
    'ColumnWidth',{134,55,77,62,55,77,62,95},'RowName',[]);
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
axDisks = plotAxes(layout,2,2);
axCases = plotAxes(layout,3,[1 2]);
caseTable = uitable(layout,'FontName',font,'RowName',[],'ColumnName', ...
    {'工况','z (m)','覆盖 %','视线','散射角 °','散射峰 F1','散射谷 F1','总场谷 F1','总谷移频 P95'}, ...
    'ColumnWidth',{105,65,63,110,65,85,85,85,105});
caseTable.Layout.Row = 4;
caseTable.Layout.Column = [1 2];
layout = page(optTab,{'1x','1x',55},1);
axOptF = plotAxes(layout,1,1);
axOptB = plotAxes(layout,2,1);
optInfo = uilabel(layout,'FontName',font,'FontColor',muted,'WordWrap','on');
optInfo.Layout.Row = 3;

panels = {axScatter,axComb,axScatterMatch,axChannelMatch,axChannel,axDelay, ...
    axImpulse,axCover,axTx,axRx,axWave,axGeometry,axDisks,axCases,axOptF,axOptB};
setappdata(fig,'SpectrumAxes',panels);
setappdata(fig,'ParameterFields',fields);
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
            'FontName',font,'ValueChangedFcn',@pending,'Tag',key);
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
    end

    function setParams(p)
        names = fieldnames(fields);
        for k = 1:numel(names)
            entry = fields.(names{k});
            entry.edit.Value = p.(names{k})*entry.factor;
        end
        model.Value = char(p.model);
        pending();
    end

    function pending(~,~)
        status.Text = '参数已修改。运行仿真后更新结果。';
        exportBtn.Enable = 'off';
    end

    function resetDefaults(~,~)
        setParams(defaults);
        runSimulation();
    end

    function softBenchmark(~,~)
        p = defaults;
        p.model = "soft";
        p.fMin = 30*p.waterSpeed/(pi*p.diameter);
        p.fMax = 32.5*p.waterSpeed/(pi*p.diameter);
        p.samples = 801;
        p.pulseSeconds = 0.020;
        p.z = 0;
        p.baselineHz = 180;
        p.toleranceHz = 30;
        p.spacingHz = 40;
        setParams(p);
        tabgroup.SelectedTab = optTab;
        runSimulation();
    end

    function applyPreset(~,~)
        p = readParams();
        if p.diameter <= 0 || p.range <= 0 || abs(p.x) >= p.range/2 || ...
                p.waterSpeed <= 0 || p.fMin <= 0 || p.fMax <= p.fMin
            uialert(fig,'请先设置有效的外径、收发间距、轴向偏移、声速和频带。','无法设定工况');
            return
        end
        a = p.diameter/2;
        r0 = sqrt(p.waterSpeed/mean([p.fMin,p.fMax])*(p.range/2+p.x)*(p.range/2-p.x)/p.range);
        zSet = [max(a/2,a-r0/2),a-r0,a,0,a+r0];
        k = find(strcmp(preset.Value,preset.Items),1);
        if zSet(k) < 0
            uialert(fig,'中心频率的第一菲涅耳区半径大于球半径，无法全覆盖。','无法设定工况');
            return
        end
        direction = 1-2*(p.z<0);
        fields.z.edit.Value = direction*zSet(k);
        pending();
        runSimulation();
    end

    function runSimulation(~,~)
        runBtn.Enable = 'off';
        exportBtn.Enable = 'off';
        status.Text = '正在求解球壳模态与有限距离声场…';
        drawnow limitrate
        cleanup = onCleanup(@() enableRun(runBtn));
        try
            p = readParams();
            f0 = mean([p.fMin,p.fMax]);
            a = p.diameter/2;
            r0 = sqrt(max(0,p.waterSpeed/f0*(p.range/2+p.x)*(p.range/2-p.x)/p.range));
            direction = 1-2*(p.z<0);
            z = direction*[max(a/2,a-r0/2),a-r0,a,0,a+r0];
            names = ["部分覆盖","恰好全覆盖","视线擦切","球心居中","无覆盖"];
            outside = hypot(p.range/2+p.x,z)>a & hypot(p.range/2-p.x,z)>a;
            keep = outside & [true,a>=r0,true,true,true] & abs(z-p.z)>1e-10;
            z = [p.z,z(keep)];
            names = ["当前设置",names(keep)];
            data = uwcSimulate(p,z);
            data.caseNames = names;
            render(data);
            last = data;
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
        f = d.frequency/1000;
        p = d.parameters;
        q = d.links(1);
        g = q.geometry;
        w = d.waveform;
        plot(axScatter,f,[q.spectra(1).level,q.spectra(2).level,q.spectra(3).level],'LineWidth',1.05);
        legend(axScatter,{'前向 0°','背向 180°',sprintf('Rx 方位 %.2f°',g.theta)},'Location','best');
        labels(axScatter,'平面波远场散射幅值','频率 (kHz)','20 log₁₀ |A / 1 m| (dB)');
        hold(axComb,'on');
        names = {'前向 0°','背向 180°','Rx 方位'};
        for k = 1:3
            a = q.spectra(k);
            plot(axComb,f,a.residual,'Color',pal(k,:),'DisplayName',names{k});
            plot(axComb,f(a.peaks),a.residual(a.peaks),'^','Color',pal(k,:),'MarkerSize',4,'HandleVisibility','off');
            plot(axComb,f(a.dips),a.residual(a.dips),'v','Color',pal(k,:),'MarkerSize',4,'HandleVisibility','off');
        end
        hold(axComb,'off');
        legend(axComb,'Location','best');
        labels(axComb,'去趋势频谱与独立检测的峰 △ / 谷 ▽','频率 (kHz)','相对局部中位数 (dB)');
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

        plot(axChannel,f,[q.insertionDB,q.spectra(4).level,zeros(size(f))],'LineWidth',1.0);
        legend(axChannel,{'Rx 总场','Rx 散射场','自由场基准'},'Location','best');
        labels(axChannel,'有限距离接收频响','频率 (kHz)','相对自由场幅值 (dB)');
        plot(axDelay,f,1000*w.groupDelay,'Color',blue);
        labels(axDelay,'总场相对群时延','频率 (kHz)','群时延 (ms)');
        gateScale = max(abs(w.h0));
        plot(axImpulse,1000*w.t,abs([w.h,w.hs,w.h0])/gateScale,'LineWidth',1.0);
        viewTime = min(max(w.pulseSeconds*0.55,12/(p.fMax-p.fMin)),max(w.t));
        xlim(axImpulse,1000*[-viewTime/4 viewTime]);
        xline(axImpulse,-1000*w.gateHalfWidth,':','HandleVisibility','off');
        xline(axImpulse,1000*w.gateHalfWidth,':','HandleVisibility','off');
        legend(axImpulse,{'总场','散射场','自由场'},'Location','best');
        labels(axImpulse,sprintf('带限冲激响应 · 早到门内能量 %+.1f dB',w.earlyEnergyDB), ...
            '相对 Rtr/c 的时间 (ms)','幅值 / 自由场峰值');
        plot(axCover,f,100*g.coverage,'Color',green,'LineWidth',1.3);
        ylim(axCover,[0 103]);
        xline(axCover,g.f0/1000,':');
        labels(axCover,'第一菲涅耳区投影覆盖率','频率 (kHz)','覆盖率 (%)');

        showSpec(axTx,w,w.specTx,'发射 LFM · 自由场基准');
        showSpec(axRx,w,w.specRx,'接收 LFM · 总信道');
        plot(axWave,w.t*1000,real([w.x,w.y]),'LineWidth',0.9);
        xlim(axWave,1000*[w.specT(1),w.specT(end)]);
        legend(axWave,{'自由场基准','总场接收'},'Location','best');
        labels(axWave,'复基带波形的实部','相对时间 (ms)','幅值');

        drawGeometry(g);
        caseInfo.Text = sprintf('Rtr = %.3f m     Rt = %.3f m     Rr = %.3f m     Rt+Rr−Rtr = %.4f m     rF(fc) = %.3f m', ...
            g.Rtr,g.Rt,g.Rr,g.excessTime*p.waterSpeed,g.r0);
        levels = [d.links.insertionDB];
        plot(axCases,f,levels,'LineWidth',0.95);
        legend(axCases,cellstr(d.caseNames),'Location','best');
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

        scale = 2/g.a;
        plot(axOptF,d.ka,scale*[imag(d.A0),d.opticalForward],'LineWidth',1.1);
        legend(axOptF,{'分波级数','前向光学定理积分'},'Location','best');
        labels(axOptF,'前向虚部与总散射截面','ka','Im f(0°)');
        hold(axOptB,'on');
        plot(axOptB,d.ka,scale*imag(d.A180),'LineWidth',1.15,'DisplayName','分波级数');
        pick = unique(round(linspace(1,numel(d.ka),35)));
        plot(axOptB,d.ka(pick),scale*real(d.opticalBack(pick)),'o','MarkerSize',4,'DisplayName','Marston 式 (18)');
        if p.model == "soft"
            plot(axOptB,d.ka,imag(-exp(-2i*d.ka)),'--','DisplayName','软球镜反射近似');
        end
        hold(axOptB,'off');
        legend(axOptB,'Location','best');
        labels(axOptB,'背向虚部与补角复振幅积分','ka','Im f(180°)');
        diag = d.diagnostics;
        optInfo.Text = sprintf(['光学积分相对误差 前向 %.2g / 背向 %.2g    |Sₙ| 偏差 %.2g    ' ...
            '末 4 阶权重占比 远场 %.2g / 链路 %.2g\n病态有效模态 %d    CIR 窗尾能量 %.2g%%'], ...
            diag.opticalForward,diag.opticalBack,diag.unitarity,diag.farTail, ...
            max([d.links.pointTail]),diag.poorSystems,100*w.wrappedFraction);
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
        plot(ax,f,back.residual,'Color',amber,'DisplayName','背向去趋势');
        plot(ax,f,target.residual,'Color',blue,'DisplayName','目标去趋势');
        for k = 1:2
            forms = {'^','v'};
            sets = {c.peaks.pairs,c.dips.pairs};
            captions = {'匹配峰','匹配谷'};
            matchedX = sets{k}(:,2)/1000;
            plot(ax,matchedX,interp1(f,target.residual,matchedX),forms{k}, ...
                'MarkerFaceColor',green,'Color',green,'DisplayName',captions{k});
        end
        hold(ax,'off');
        legend(ax,'Location','best');
        labels(ax,name,'频率 (kHz)','相对局部中位数 (dB)');
    end

    function row = matchRow(name,tooth,m)
        row = {name,tooth,m.backCount,m.forwardCount,size(m.pairs,1), ...
            round(m.precision,3),round(m.recall,3),round(m.f1,3), ...
            round(m.medianErrorHz,1),round(m.shiftP95F1,3)};
    end

    function drawGeometry(g)
        ang = linspace(0,2*pi,240);
        hold(axGeometry,'on');
        plot(axGeometry,[-g.Rtr/2,g.Rtr/2],[0,0],'--','Color',muted);
        plot(axGeometry,[-g.Rtr/2,g.x,g.Rtr/2],[0,g.z,0],':','Color',blue,'LineWidth',1.1);
        patch(axGeometry,g.x+g.a*cos(ang),g.z+g.a*sin(ang),blue,'FaceAlpha',0.18,'EdgeColor',blue);
        patch(axGeometry,g.x+g.b*cos(ang),g.z+g.b*sin(ang),[1 1 1],'EdgeColor',blue);
        plot(axGeometry,[-g.Rtr/2,g.Rtr/2],[0,0],'o','Color',ink,'MarkerFaceColor',ink);
        plot(axGeometry,g.x,g.z,'+','Color',ink);
        text(axGeometry,-g.Rtr/2,0,'  Tx','FontName',font,'VerticalAlignment','bottom');
        text(axGeometry,g.Rtr/2,0,'  Rx','FontName',font,'VerticalAlignment','bottom');
        hold(axGeometry,'off');
        axis(axGeometry,'equal');
        labels(axGeometry,'Tx–球心–Rx 纵剖面','沿程 x (m)','垂向 z (m)');
        hold(axDisks,'on');
        patch(axDisks,g.r0*cos(ang),g.r0*sin(ang),green,'FaceAlpha',0.25,'EdgeColor',green,'DisplayName','第一菲涅耳区');
        patch(axDisks,g.a*cos(ang),g.z+g.a*sin(ang),blue,'FaceAlpha',0.28,'EdgeColor',blue,'DisplayName','球体投影');
        plot(axDisks,0,0,'+','Color',ink,'HandleVisibility','off');
        hold(axDisks,'off');
        axis(axDisks,'equal');
        legend(axDisks,'Location','best');
        labels(axDisks,sprintf('%s · %.1f%% @ %.2f kHz',g.state,100*g.coverage0,g.f0/1000), ...
            '横向 (m)','垂向 z (m)');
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
