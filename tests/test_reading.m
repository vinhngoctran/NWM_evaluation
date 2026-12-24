function tests = test_reading
%TEST_READING  Write small input files, read them, and check every value.

tests = functiontests(localfunctions);
end

function setupOnce(~)
addpath(fileparts(fileparts(mfilename('fullpath'))));
config;   % adds src to the path
end

function setup(t)
fixture = matlab.unittest.fixtures.TemporaryFolderFixture;
t.TestData.Folder = t.applyFixture(fixture).Folder;
end

function test_observations(t)
file = fullfile(t.TestData.Folder, 'station_hourly.nc');
write(file, 'time', {'time', 3}, int64([0 1 2]), 'hours since 2025-01-01 00:00:00');
write(file, 'streamflow_cms', {'time', 3}, [1.5 -2 NaN], 'cubic meters per second');
write(file, 'gage_height_m', {'time', 3}, [0.5 0.6 -999], 'meters');
observed = read_observations(file, 2025);
verifyEqual(t, observed.Time, datetime(2025, 1, 1, 0:2, 0, 0, 'TimeZone', 'UTC')');
verifyEqual(t, observed.Flow, [1.5 NaN NaN]');
verifyEqual(t, observed.Stage, [0.5 0.6 NaN]');
verifyEqual(t, observed.HasRecord, logical([1 1 0])');
end

function test_nwm_forecast(t)
file = fullfile(t.TestData.Folder, 'station_NWM_Q_forecast.nc');
issue = posixtime(datetime(2025, 1, 1, [0 1], 0, 0, 'TimeZone', 'UTC'));
units = 'seconds since 1970-01-01 00:00:00 UTC';
both = {'lead_time', 3, 'time', 2};
write(file, 'forecast_reference_time', {'time', 2}, int64(issue), units);
write(file, 'lead_time', {'lead_time', 3}, int16(1:3), 'hours');
write(file, 'valid_time', both, int64(issue + 3600 * (1:3)'), units);
write(file, 'lead_status', both, int8([1 1 1; 1 2 1]'), '1');
write(file, 'streamflow', both, single([1 2 3; 4 5 -6]'), 'm3 s-1');
text = repmat(char([double('v3.0') zeros(1, 12)])', 1, 3, 2);
nccreate(file, 'nwm_version', 'Dimensions', {'version_strlen', 16, 'lead_time', 3, 'time', 2}, ...
    'Datatype', 'char');
ncwrite(file, 'nwm_version', text);

forecast = read_forecast(file, "NWM", 2025, [1 2 3]);
verifyEqual(t, forecast.Flow, [1 2 3; 4 NaN NaN]);   % not extracted, and negative
verifyEqual(t, forecast.Lead, [1 2 3]);
verifyTrue(t, all(forecast.Version == "v3.0", 'all'));
verifyEqual(t, forecast.Valid(2, 3), datetime(2025, 1, 1, 4, 0, 0, 'TimeZone', 'UTC'));
verifyEqual(t, read_forecast(file, "NWM", 2025, 2).Flow, [2; NaN]);
verifyEmpty(t, read_forecast(file, "NWM", 2020, 1:3).Flow);
end

function write(file, name, dimensions, values, units)
nccreate(file, name, 'Dimensions', dimensions, 'Datatype', class(values), 'Format', 'netcdf4');
ncwrite(file, name, values);
ncwriteatt(file, name, 'units', units);
end
