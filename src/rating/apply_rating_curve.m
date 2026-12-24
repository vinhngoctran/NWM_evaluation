function flow = apply_rating_curve(curve, stage)
%APPLY_RATING_CURVE  Discharge in m3/s for these stages in m.
%   Stages outside the range observed in the year of the curve give NaN.
%   Curves are never extrapolated.

flow = nan(size(stage));
if ~curve.Valid
    return
end
inside = stage >= curve.StageRange(1) & stage <= curve.StageRange(2);
if curve.Form == "power law"
    flow(inside) = curve.a * max(stage(inside) - curve.h0, 0).^curve.b;
else
    flow(inside) = interp1(curve.KnotStage, curve.KnotFlow, stage(inside), 'pchip', NaN);
end
flow(~isfinite(flow) | flow < 0) = NaN;
end
