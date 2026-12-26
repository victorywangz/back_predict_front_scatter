function s = uwcComb(f,level,p)
%UWCCOMB Independently detect prominent peaks and dips on a local baseline.
df = f(2)-f(1);
width = min(numel(f),2*max(1,round(p.baselineHz/(2*df)))+1);
s.level = level;
s.residual = level-movmedian(level,width);
s.peaks = extrema(s.residual,df,p);
s.dips = extrema(-s.residual,df,p);
[s.peakSpacing,s.peakCV,s.peakRegular] = regularity(f(s.peaks));
[s.dipSpacing,s.dipCV,s.dipRegular] = regularity(f(s.dips));
end

function pick = extrema(y,df,p)
half = max(1,round(p.baselineHz/(2*df)));
n = numel(y);
idx = find(y(2:n-1)>y(1:n-2) & y(2:n-1)>=y(3:n))+1;
prominence = zeros(size(idx));
for j = 1:numel(idx)
    i = idx(j);
    left = y(max(1,i-half):i-1);
    right = y(i+1:min(n,i+half));
    stopLeft = find(left>y(i),1,'last');
    stopRight = find(right>y(i),1);
    if ~isempty(stopLeft)
        left = left(stopLeft:end);
    end
    if ~isempty(stopRight)
        right = right(1:stopRight);
    end
    prominence(j) = y(i)-max(min(left),min(right));
end
idx = idx(prominence>=p.prominenceDB);
prominence = prominence(prominence>=p.prominenceDB);
[~,order] = sort(prominence,'descend');
excluded = false(n,1);
separation = max(0,ceil(p.spacingHz/df)-1);
pick = zeros(numel(idx),1);
count = 0;
for j = order.'
    i = idx(j);
    if ~excluded(i)
        count = count+1;
        pick(count) = i;
        excluded(max(1,i-separation):min(n,i+separation)) = true;
    end
end
pick = sort(pick(1:count));
end

function [spacing,cv,flag] = regularity(f)
delta = diff(f);
spacing = NaN;
cv = NaN;
if ~isempty(delta)
    spacing = median(delta);
end
if numel(delta) >= 2
    cv = std(delta)/mean(delta);
end
flag = numel(f)>=4 && cv<=0.25;
end
