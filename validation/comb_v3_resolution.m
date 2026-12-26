validationDir = fileparts(mfilename('fullpath'));
cd(fullfile(validationDir,'..','UWC_Sphere_Channel_v3'));
root = validationDir;
p = uwcDefaults();
p.fMin = 7750;
p.fMax = 11750;
p.samples = 6401;
fullResult = uwcSimulate(p);
f0 = fullResult.frequency;
y0 = 20*log10(max(abs([fullResult.A0,fullResult.A180]),1e-15));
save(fullfile(root,'v3_dense.mat'),'fullResult');
fprintf('Dense base solved, optical %.3g\n',fullResult.diagnostics.opticalBack);
for st = [1,2,4,8]
    sel = find(f0>=8600 & f0<=11300);
    sel = sel(1:st:end);
    s = [uwcComb(f0(sel),y0(sel,1),p),uwcComb(f0(sel),y0(sel,2),p)];
    fprintf('Initial setting df %.3f Hz, CV %.3f / %.3f\n',f0(sel(2))-f0(sel(1)),s(1).peakCV,s(2).peakCV);
    fprintf('  forward %g',f0(sel(s(1).peaks))); fprintf('\n');
    fprintf('  back %g',f0(sel(s(2).peaks))); fprintf('\n');
end

score = zeros(0,14);
for flo = 8000:50:9250
    for width = [2450,2500,2600,2700,2800,3000,3200,3450,3550]
        fhi=flo+width;
        if fhi>f0(end)
            continue
        end
        sel=find(f0>=flo & f0<=fhi);
        for prominence = [0.8,1,1.2,1.5,1.8,2.2]
            p.prominenceDB=prominence;
            for baseline = [850,1000,1200,1500]
                p.baselineHz=baseline;
                for spacing = [250,300,350,400]
                    p.spacingHz=spacing;
                    agree = true;
                    merit = zeros(3,6);
                    for h = 1:3
                        idx=sel(1:2^(h-1):end);
                        f=f0(idx);
                        a=uwcComb(f,y0(idx,1),p);
                        b=uwcComb(f,y0(idx,2),p);
                        if numel(a.peaks)<5 || numel(b.peaks)<5 || max([a.peakCV,b.peakCV])>0.07
                            agree=false;
                            break
                        end
                        if h == 1
                            fa = f(a.peaks);
                            fb = f(b.peaks);
                        elseif numel(fa)~=numel(a.peaks) || numel(fb)~=numel(b.peaks) || ...
                                max(abs(fa-f(a.peaks)))>5 || max(abs(fb-f(b.peaks)))>5
                            agree = false;
                            break
                        end
                        cm=uwcCompareComb(f,b,a,p);
                        merit(h,:)=[numel(a.peaks),numel(b.peaks),a.peakCV,b.peakCV,cm.peaks.f1,cm.peaks.shiftP95F1];
                    end
                    if agree
                        score(end+1,:)=[flo,fhi,prominence,baseline,spacing,min(merit(:,1)),min(merit(:,2)), ...
                            median(diff(fa)),median(diff(fb)),max(merit(:,3)),max(merit(:,4)),min(merit(:,5)), ...
                            max(merit(:,6)),cm.peaks.medianErrorHz];
                    end
                end
            end
        end
    end
end
fprintf('Robust candidates %d\n',size(score,1));
if ~isempty(score)
    [~,order]=sortrows([score(:,12)-score(:,13),score(:,12),min(score(:,6:7),[],2), ...
        -max(score(:,10:11),[],2),score(:,3),-(score(:,2)-score(:,1))],[-1,-2,-3,-4,-5,-6]);
    score=score(order,:);
    save(fullfile(root,'v3_robust.mat'),'score');
    for k=1:min(34,size(score,1))
        fprintf('%.0f %.0f prom %.2f base %.0f sep %.0f, n %g/%g, spacing %.2f/%.2f, CV %.3f/%.3f, F1 %.2f (p95 %.2f), err %g\n',score(k,:));
    end
end
