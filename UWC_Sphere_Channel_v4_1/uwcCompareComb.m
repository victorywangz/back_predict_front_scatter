function c = uwcCompareComb(f,back,forward,p)
%UWCCOMPARECOMB Use backscatter tooth frequencies as predictions, zero shift.
c.peaks = compare(f(back.peaks),f(forward.peaks),f,p.toleranceHz);
c.dips = compare(f(back.dips),f(forward.dips),f,p.toleranceHz);
a = back.residual-mean(back.residual);
b = forward.residual-mean(forward.residual);
c.correlation = (a.'*b)/max(realmin,norm(a)*norm(b));
if norm(a)==0 || norm(b)==0
    c.correlation = NaN;
end
end

function s = compare(back,forward,f,tol)
match = matchPairs(back,forward,tol);
nb = numel(back);
nf = numel(forward);
nm = size(match,1);
s = struct('backCount',nb,'forwardCount',nf,'pairs',match,'precision',NaN, ...
    'recall',NaN,'f1',NaN,'medianErrorHz',NaN,'shiftMedianF1',NaN,'shiftP95F1',NaN);
if nb > 0
    s.precision = nm/nb;
end
if nf > 0
    s.recall = nm/nf;
end
if nm > 0
    s.medianErrorHz = median(abs(match(:,1)-match(:,2)));
end
if nb > 0 && nf > 0
    s.f1 = 2*nm/(nb+nf);
    span = f(end)-f(1);
    offsets = span*(1:39)/40;
    null = nan(size(offsets));
    for j = find(min(offsets,span-offsets)>tol)
        rotated = sort(f(1)+mod(back-f(1)+offsets(j),span));
        null(j) = 2*size(matchPairs(rotated,forward,tol),1)/(nb+nf);
    end
    null = sort(null(isfinite(null)));
    if ~isempty(null)
        s.shiftMedianF1 = median(null);
        s.shiftP95F1 = null(ceil(0.95*numel(null)));
    end
end
end

function pairs = matchPairs(a,b,tolerance)
% Earliest compatible ordered pairing maximizes the number of matches.
i = 1;
j = 1;
count = 0;
pairs = zeros(min(numel(a),numel(b)),2);
while i <= numel(a) && j <= numel(b)
    delta = a(i)-b(j);
    if abs(delta) <= tolerance
        count = count+1;
        pairs(count,:) = [a(i),b(j)];
        i = i+1;
        j = j+1;
    elseif delta < 0
        i = i+1;
    else
        j = j+1;
    end
end
pairs = pairs(1:count,:);
end
