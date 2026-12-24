function threshold = threshold_at(thresholds, time, cfg)
%THRESHOLD_AT  Threshold of the calendar year of each time.
%   THRESHOLDS holds one value per year of cfg.Years for one flood category.

threshold = nan(size(time));
for y = 1:numel(cfg.Years)
    threshold(year(time) == cfg.Years(y)) = thresholds(y);
end
end
