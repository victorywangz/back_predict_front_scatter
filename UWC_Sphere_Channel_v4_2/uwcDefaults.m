function p = uwcDefaults(profile)
%UWCDEFAULTS Verified amplitude comb, Marston soft sphere, or wideband shell.
if nargin == 0
    profile = "marston";
end
p = struct('diameter',1.30,'thickness',0.020,'range',6,'x',0,'z',0.42, ...
    'waterSpeed',1500,'waterDensity',1025,'shellDensity',7850, ...
    'longitudinalSpeed',5900,'shearSpeed',3200,'cavitySpeed',343, ...
    'cavityDensity',1.225,'fMin',4000,'fMax',20000,'samples',1601, ...
    'extraOrders',0,'model',"elastic",'baselineHz',1200, ...
    'prominenceDB',1.0,'spacingHz',90,'toleranceHz',100,'pulseSeconds',0.012);
p.shape = "sphere";
switch string(profile)
    case "comb"
        p.fMin = 8000;
        p.fMax = 10700;
        p.samples = 2161;
        p.prominenceDB = 1.2;
        p.spacingHz = 300;
        p.toleranceHz = 60;
    case {"marston","marston-wide"}
        p.model = "soft";
        p.x = 0;
        p.z = 0;
        % Fig. 2 specifies ka; the radius and water speed set the Hz scale.
        ka = [30,32.5];
        p.samples = 1001;
        if string(profile) == "marston-wide"
            ka = [24,42];
            p.samples = 1801;
        end
        frequency = ka*p.waterSpeed/(pi*p.diameter);
        p.fMin = frequency(1);
        p.fMax = frequency(2);
        p.baselineHz = 600;
        p.spacingHz = 90;
        p.toleranceHz = 60;
    case "steel"
        % Retain the original finite-distance, air-filled steel-shell example.
    otherwise
        error('uwc:DefaultProfile','未知默认工况：%s。',profile);
end
end
