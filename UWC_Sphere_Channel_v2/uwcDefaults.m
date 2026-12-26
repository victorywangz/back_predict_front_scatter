function p = uwcDefaults(profile)
%UWCDEFAULTS Marston (2001) soft sphere, or the earlier steel-shell example.
if nargin == 0
    profile = "marston";
end
p = struct('diameter',1.30,'thickness',0.020,'range',6,'x',0,'z',0.42, ...
    'waterSpeed',1500,'waterDensity',1025,'shellDensity',7850, ...
    'longitudinalSpeed',5900,'shearSpeed',3200,'cavitySpeed',343, ...
    'cavityDensity',1.225,'fMin',4000,'fMax',20000,'samples',1601, ...
    'extraOrders',0,'model',"elastic",'baselineHz',1200, ...
    'prominenceDB',1.0,'spacingHz',90,'toleranceHz',100,'pulseSeconds',0.012);
switch string(profile)
    case "marston"
        p.model = "soft";
        p.z = 0;
        ka = [24,42];
        frequency = ka*p.waterSpeed/(pi*p.diameter);
        p.fMin = frequency(1);
        p.fMax = frequency(2);
        p.samples = 1801;
        p.baselineHz = 600;
        p.spacingHz = 90;
        p.toleranceHz = 60;
    case "steel"
        % Retain the original finite-distance, air-filled steel-shell example.
    otherwise
        error('uwc:DefaultProfile','未知默认工况：%s。',profile);
end
end
