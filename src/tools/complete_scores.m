function complete = complete_scores(region)
%COMPLETE_SCORES  Stations with defined POD, FAR and CSI for both models.
%   Action threshold, at lead times of both 6 and 12 hours (Figure 4).

values = [region.POD(:, [6 12], 1, :), region.FAR(:, [6 12], 1, :), region.CSI(:, [6 12], 1, :)];
complete = all(isfinite(values), [2 3 4]);
end
