function forecast = keep_study_period(forecast, cfg)
%KEEP_STUDY_PERIOD  Remove values outside the study period or of another version.
%   Issue time and valid time must both lie in the study period. For the NWM,
%   the version label of each value must equal cfg.Version.

outside = forecast.Issue < cfg.StudyStart | forecast.Issue > cfg.StudyEnd ...
    | forecast.Valid < cfg.StudyStart | forecast.Valid > cfg.StudyEnd;
forecast.Flow(outside) = NaN;
if any(strlength(forecast.Version) > 0, 'all')
    forecast.Flow(forecast.Version ~= cfg.Version) = NaN;
end
end
