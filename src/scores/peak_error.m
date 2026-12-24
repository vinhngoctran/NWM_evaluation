function [PE, TPE] = peak_error(forecast, validTime, crest, crestTime)
%PEAK_ERROR  Peak error and time-to-peak error of ONE issued forecast.
%   FORECAST and VALIDTIME hold the values of a single forecast in order of
%   lead time. The forecast peak is the largest of them; the first one is used
%   if values are tied.
%
%   PE  = 100 * (forecast peak - observed peak) / observed peak, in percent
%   TPE = time of forecast peak - time of observed peak, in hours

[peak, k] = max(forecast);
PE = 100 * (peak - crest) / crest;
TPE = hours(validTime(k) - crestTime);
end
