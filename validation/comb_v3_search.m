validationDir = fileparts(mfilename('fullpath'));
cd(fullfile(validationDir,'..','UWC_Sphere_Channel_v2'));
root = validationDir;
load(fullfile(root,'refined.mat'),'fine','local');
data = {fine,local};
out = zeros(0,15);
for source = 1:numel(data)
    d = data{source};
    p = d.parameters;
    spectrum = 20*log10(max(abs([d.A0,d.A180]),1e-15));
    freq = d.frequency;
    for flo = 7750:50:9250
        for width = [2500,2700,3000,3250,3500,3750,4000]
            fhi=flo+width;
            if flo<freq(1) || fhi>freq(end)
                continue
            end
            keep=freq>=flo & freq<=fhi;
            f=freq(keep);
            y=spectrum(keep,:);
            p.toleranceHz=60;
            for prominence = [0.75,1,1.25,1.5]
                p.prominenceDB=prominence;
                for baseline = [850,1000,1200,1500]
                    p.baselineHz=baseline;
                    for spacing = [150,200,250,300]
                        p.spacingHz=spacing;
                        fa=uwcComb(f,y(:,1),p);
                        if ~fa.peakRegular || numel(fa.peaks)<5
                            continue
                        end
                        ba=uwcComb(f,y(:,2),p);
                        if ~ba.peakRegular || numel(ba.peaks)<5
                            continue
                        end
                        cm=uwcCompareComb(f,ba,fa,p);
                        s=cm.peaks;
                        out(end+1,:)=[source,flo,fhi,prominence,baseline,spacing, ...
                            numel(fa.peaks),numel(ba.peaks),fa.peakSpacing,ba.peakSpacing, ...
                            fa.peakCV,ba.peakCV,s.f1,s.shiftP95F1,s.medianErrorHz];
                    end
                end
            end
        end
    end
end
fprintf('Candidate settings %d\n',size(out,1));
if ~isempty(out)
    [~,num]=sortrows([out(:,13)-out(:,14),out(:,13),min(out(:,7:8),[],2),-max(out(:,11:12),[],2),out(:,4)],[-1,-2,-3,-4,-5]);
    saved=out(num,:);
    format shortG
    disp(saved(1:min(65,size(saved,1)),:));
    save(fullfile(root,'v3_candidates.mat'),'saved');
end
