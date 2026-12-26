function g = uwcGeometry(p,z)
%UWCGEOMETRY Link distances and paraxial first-Fresnel cross section.
a = p.diameter/2;
L = p.range;
g.x = p.x;
g.z = z;
g.a = a;
g.b = a-p.thickness;
g.Rtr = L;
g.d1 = L/2+p.x;
g.d2 = L/2-p.x;
g.Rt = hypot(g.d1,z);
g.Rr = hypot(g.d2,z);
g.f = linspace(p.fMin,p.fMax,p.samples).';
g.f0 = mean([p.fMin p.fMax]);
g.fresnel = sqrt((p.waterSpeed./g.f)*(g.d1*g.d2/L));
g.r0 = sqrt((p.waterSpeed/g.f0)*(g.d1*g.d2/L));
g.cylinder = isfield(p,'shape') && string(p.shape)=="cylinder";
if g.cylinder
    g.coverage = stripCoverage(g.fresnel,a,z);
    g.coverage0 = stripCoverage(g.r0,a,z);
else
g.coverage = diskCoverage(g.fresnel,a,abs(z));
g.coverage0 = diskCoverage(g.r0,a,abs(z));
end
g.cosTheta = (g.d1*g.d2-z^2)/(g.Rt*g.Rr);
g.theta = acosd(max(-1,min(1,g.cosTheta)));
g.excessTime = (g.Rt+g.Rr-L)/p.waterSpeed;
tol = 1e-9*max([a,g.r0,abs(z),1]);
if abs(abs(z)-a) <= tol
    g.ray = "视线擦切";
elseif abs(z) < a
    g.ray = "视线穿过目标";
else
    g.ray = "视线避开目标";
end
if abs(a-abs(z)-g.r0) <= tol
    g.state = "恰好全覆盖";
elseif a > abs(z)+g.r0
    g.state = "全覆盖";
elseif abs(z) >= a+g.r0-tol
    g.state = "无覆盖";
else
    g.state = "部分覆盖";
end
end

function fraction = diskCoverage(r,a,d)
fraction = zeros(size(r));
inside = d <= abs(r-a);
fraction(inside) = min(a,r(inside)).^2./r(inside).^2;
cross = ~inside & d < r+a;
rc = r(cross);
u = (d^2+rc.^2-a^2)./(2*d*rc);
v = (d^2+a^2-rc.^2)./(2*d*a);
triangle = sqrt(max(0,(-d+rc+a).*(d+rc-a).*(d-rc+a).*(d+rc+a)));
area = rc.^2.*acos(max(-1,min(1,u)))+a^2*acos(max(-1,min(1,v)))-triangle/2;
fraction(cross) = max(0,min(1,area./(pi*rc.^2)));
end

function f = stripCoverage(r,a,z)
lo = min(1,max(-1,(z-a)./r));
hi = min(1,max(-1,(z+a)./r));
primitive = @(u) asin(u)+u.*sqrt(max(0,1-u.^2));
f = max(0,min(1,(primitive(hi)-primitive(lo))/pi));
end
