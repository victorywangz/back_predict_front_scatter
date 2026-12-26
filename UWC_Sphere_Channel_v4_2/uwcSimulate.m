function out = uwcSimulate(p,zValues)
%UWCSIMULATE Elastic spherical-shell scattering and point-source channel.
% Time convention exp(-i*omega*t), G0 = exp(i*k*R)/R.
if nargin < 2
    zValues = p.z;
end
validateInputs(p,zValues);
cylinder = isfield(p,'shape') && string(p.shape)=="cylinder";
g = uwcGeometry(p,zValues(1));
k = 2*pi*g.f/p.waterSpeed;
ka = k*g.a;
orders = ceil(ka+4*ka.^(1/3)+14)+p.extraOrders;
n = 0:max(orders);
weight = 2*n+1;
if cylinder
    weight = 2- (n==0);
end
T = complex(zeros(numel(k),numel(n)));
poorSystems = 0;
for i = 1:numel(k)
    ni = 0:orders(i);
    x = ka(i);
    [j,dj] = radial('j',x,ni,cylinder);
    [y,dy] = radial('y',x,ni,cylinder);
    switch string(p.model)
        case "soft"
            T(i,ni+1) = -j./complex(j,y);
        case "rigid"
            T(i,ni+1) = -dj./complex(dj,dy);
        case "elastic"
            [T(i,ni+1),poor] = elasticModes(p,g,x,ni,j,dj,y,dy,cylinder);
            poorSystems = poorSystems+poor;
    end
end
modal = (-1i./k).*T.*weight;
if cylinder
    modal = -1i*sqrt(2./(pi*k)).*T.*weight;
end
A0 = sum(modal,2);
A180 = modal*((-1).^n).';
active = n <= orders;
tail = active & n > orders-4;
% Marston Eq. (13) / Eq. (18), Gauss-Legendre u=cos(theta).
quadratureSize = numel(n)+1;
q = 1:quadratureSize-1;
off = q./sqrt(4*q.^2-1);
[V,u] = eig(diag(off,1)+diag(off,-1),'vector');
w = 2*V(1,:).^2;
Aplus = modal*legendreRows(u,n).';
Aminus = modal*legendreRows(-u,n).';
opticalForward = (k/2).*sum(abs(Aplus).^2.*w,2);
opticalBack = (k/2).*sum(Aplus.*conj(Aminus).*w,2);

crossSection = 4*pi*opticalForward./k;
if cylinder
    % In two dimensions cosine orthogonality gives the angular integrals.
    power = abs(T).^2.*weight;
    opticalForward = sqrt(2./(pi*k)).*sum(power,2);
    opticalBack = sqrt(2./(pi*k)).*(power*((-1).^n).');
    crossSection = 4./k.*sum(power,2);
end
out = struct('parameters',p,'frequency',g.f,'ka',ka,'orders',orders, ...
    'A0',A0,'A180',A180,'T',T,'opticalForward',opticalForward, ...
    'opticalBack',opticalBack,'crossSection',crossSection);
out.diagnostics = struct('unitarity',max(abs(abs(1+2*T(:))-1)), ...
    'opticalForward',scaledError(imag(A0),opticalForward), ...
    'opticalBack',scaledError(imag(A180),opticalBack), ...
    'farTail',max(sum(abs(modal).*tail,2)./max(sum(abs(modal),2),realmin)), ...
    'poorSystems',poorSystems);

A0stats = uwcComb(g.f,db(A0),p);
backStats = uwcComb(g.f,db(A180),p);
for i = 1:numel(zValues)
    g = uwcGeometry(p,zValues(i));
    ht = exteriorHankel(k*g.Rt,n,active,cylinder);
    hr = exteriorHankel(k*g.Rr,n,active,cylinder);
    terms = (1i*k).*T.*ht.*hr.*weight;
    % Green-function addition theorem uses the direction toward the source.
    P = legendreRows(g.cosTheta,n).';
    Hback = (1i*k).*sum(T.*ht.^2.*weight,2);
    H0 = exp(1i*k*g.Rtr)/g.Rtr;
    if cylinder
        % Graf addition theorem with outgoing line-source Green function.
        terms = (1i/4)*T.*ht.*hr.*weight;
        P = cosd(g.theta*n).';
        Hback = (1i/4)*sum(T.*ht.^2.*weight,2);
        H0 = (1i/4)*besselh(0,1,k*g.Rtr);
    end
    pointTerms = terms.*((-1).^n).*P.';
    pointTail = max(sum(abs(pointTerms).*tail,2)./max(sum(abs(pointTerms),2),realmin));
    Hs = sum(pointTerms,2);
    Atheta = modal*P;
    H = H0+Hs;
    link = struct('geometry',g,'Atheta',Atheta,'H0',H0,'Hs',Hs, ...
        'Hback',Hback,'H',H,'insertionDB',db(H./H0),'pointTail',pointTail);
    link.spectra = [A0stats,backStats,uwcComb(g.f,db(Atheta),p), ...
        uwcComb(g.f,db(Hs./H0),p),uwcComb(g.f,link.insertionDB,p)];
    compare = cell(1,4);
    for j = 1:4
        indices = [1 3 4 5];
        compare{j} = uwcCompareComb(g.f,backStats,link.spectra(indices(j)),p);
    end
    link.compare = [compare{:}];
    if i == 1
        out.links = repmat(link,1,numel(zValues));
        out.angleTerms = terms.*((-1).^n);
    end
    out.links(i) = link;
end
out.waveform = uwcWaveform(out.frequency,out.links(1),p.pulseSeconds);
end

function [t,poor] = elasticModes(p,g,x,n,j,dj,y,dy,cylinder)
% Dimensionless radius q=r/a. Scale displacement by 1/(rho_w omega^2 a).
% At both interfaces impose u_r = rho_w/rho_f dp/dq, sigma_rr = -p,
% and sigma_rt = 0. Each spherical order is independent.
b = g.b/g.a;
xl = x*p.waterSpeed/p.longitudinalSpeed;
xs = x*p.waterSpeed/p.shearSpeed;
xc = x*p.waterSpeed/p.cavitySpeed;
shear = (p.shellDensity/p.waterDensity)/(xs^2);
lame = (p.shellDensity/p.waterDensity)/(xl^2)-2*shear;
outer = shellTraces(1,xl,xs,n,lame,shear,cylinder);
inner = shellTraces(b,xl,xs,n,lame,shear,cylinder);
[core,dcore] = radial('j',xc*b,n,cylinder);
h = complex(j,y);
dh = complex(dj,dy);
t = complex(zeros(size(n)));
poor = 0;
for m = 1:numel(n)
    M = [-x*dh(m), outer(1,:,m), 0;
          h(m),    outer(2,:,m), 0;
          0,       outer(3,:,m), 0;
          0,       inner(1,:,m), -xc*dcore(m)*p.waterDensity/p.cavityDensity;
          0,       inner(2,:,m), core(m);
          0,       inner(3,:,m), 0];
    rhs = [x*dj(m); -j(m); 0; 0; 0; 0];
    if n(m) == 0
        rows = [1 2 4 5];
        M = M(rows,[1 2 3 6]);
        rhs = rhs(rows);
    end
    cols = max(abs(M),[],1);
    if any(~isfinite(M(:))) || any(cols == 0)
        error('uwc:BasisRange','球壳基函数超出数值范围。请缩小频率或材料参数范围，或增大内半径。');
    end
    M = M./cols;
    rows = max(abs(M),[],2);
    M = M./rows;
    sol = M\(rhs./rows);
    t(m) = sol(1)/cols(1);
    if abs(t(m)) > 1e-7 && rcond(M) < 1e-12
        poor = poor+1;
    end
end
if any(~isfinite(t))
    error('uwc:BoundarySolve','边界方程求解失败，请检查球壳与介质参数。');
end
end

function B = shellTraces(q,xl,xs,n,lambda,mu,cylinder)
ell = n.*(n+1);
radialDimension = 2;
if cylinder
    ell = n.^2;
    radialDimension = 1;
end
B = zeros(3,4,numel(n));
kind = {'j','y'};
for col = 1:2
    [z,dz] = radial(kind{col},xl*q,n,cylinder);
    d = xl*dz;
    d2 = -radialDimension*d/q+(ell/q^2-xl^2).*z;
    B(:,col,:) = reshape([d; -lambda*xl^2*z+2*mu*d2; ...
        2*mu*(d/q-z/q^2)],3,1,[]);
    if cylinder
        B(3,col,:) = reshape(-2*mu*n.*(d/q-z/q^2),1,1,[]);
    end
    [z,dz] = radial(kind{col},xs*q,n,cylinder);
    d = xs*dz;
    d2 = -radialDimension*d/q+(ell/q^2-xs^2).*z;
    B(:,col+2,:) = reshape([ell.*z/q; 2*mu*ell.*(d/q-z/q^2); ...
        mu*(d2+(ell-2).*z/q^2)],3,1,[]);
    if cylinder
        B(:,col+2,:) = reshape([n.*z/q; 2*mu*n.*(d/q-z/q^2); ...
            mu*(-d2+d/q-ell.*z/q^2)],3,1,[]);
    end
end
end

function [z,dz] = radial(kind,x,n,cylinder)
scale = sqrt(pi/(2*x));
m = [n n(end)+1]+0.5;
if cylinder
    scale = 1;
    m = [n n(end)+1];
end
switch kind
    case 'j'
        all = scale*besselj(m,x);
    case 'y'
        all = scale*bessely(m,x);
end
z = all(1:end-1);
dz = n./x.*z-all(2:end);
end

function H = exteriorHankel(x,n,active,cylinder)
X = repmat(x,1,numel(n));
N = repmat(n+0.5,numel(x),1);
H = complex(zeros(size(X)));
if cylinder
    N = N-0.5;
    H(active) = besselh(N(active),1,X(active));
    return
end
H(active) = sqrt(pi./(2*X(active))).*besselh(N(active),1,X(active));
end

function P = legendreRows(u,n)
u = max(-1,min(1,u(:)));
P = ones(numel(u),numel(n));
P(:,2) = u;
for j = 2:n(end)
    P(:,j+1) = ((2*j-1)*u.*P(:,j)-(j-1)*P(:,j-1))/j;
end
end

function e = scaledError(a,b)
e = max(abs(a-b))/max([max(abs(a)),max(abs(b)),realmin]);
end

function y = db(x)
y = 20*log10(max(abs(x),1e-15));
end

function validateInputs(p,z)
positive = [p.diameter p.thickness p.range p.waterSpeed p.waterDensity ...
    p.shellDensity p.longitudinalSpeed p.shearSpeed p.cavitySpeed p.cavityDensity ...
    p.fMin p.fMax p.baselineHz p.prominenceDB p.spacingHz p.toleranceHz p.pulseSeconds];
if any(~isfinite([positive p.x z(:).' p.samples p.extraOrders])) || any(positive <= 0)
    error('uwc:Input','请输入有限的数值。介质、频率、阈值和尺寸参数须大于零。');
end
if p.fMax <= p.fMin || mod(p.samples,2) ~= 1 || ~ismember(p.samples,101:2:8001)
    error('uwc:Frequency','须满足 0 < f_min < f_max，频点数须为 101–8001 的奇数。');
end
if ~ismember(p.extraOrders,0:16) || ~ismember(string(p.model),["elastic","rigid","soft"])
    error('uwc:Model','请选择有效的模型和 0–16 的额外模态阶数。');
end
a = p.diameter/2;
if abs(p.x) >= p.range/2 || ...
        any(hypot(p.range/2+p.x,z) <= a | hypot(p.range/2-p.x,z) <= a,'all')
    error('uwc:Geometry','球心投影须位于 Tx/Rx 之间，且 Tx/Rx 位于球外。');
end
if string(p.model) == "elastic"
    if p.thickness >= a
        error('uwc:Thickness','弹性球壳的厚度须小于外半径。');
    end
    if p.longitudinalSpeed <= sqrt(4/3)*p.shearSpeed
        error('uwc:Material','弹性壳须满足 cL > sqrt(4/3)·cS，使体积模量为正。');
    end
end
if 2*pi*p.fMax*a/p.waterSpeed > 100
    error('uwc:OrderRange','当前求解器要求频带上沿 ka ≤ 100。可减小外径或频带上限。');
end
end
