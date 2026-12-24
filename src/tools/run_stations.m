function [results, errors] = run_stations(task, stationIDs, inputs, cfg)
%RUN_STATIONS  Run the same task for many stations, in parallel if requested.
%   [results, errors] = RUN_STATIONS(task, stationIDs, inputs, cfg) calls
%       results{k} = task(stationIDs(k), inputs{k})
%   Leave INPUTS empty if the task needs only the station ID. A station that
%   fails gives an empty result and one row in the table ERRORS.

n = numel(stationIDs);
if isempty(inputs)
    inputs = cell(n, 1);
end
results = cell(n, 1);
message = strings(n, 1);
progress = progress_printer(n);

if cfg.NumWorkers > 0 && n > 1
    if isempty(gcp('nocreate'))
        parpool('Processes', cfg.NumWorkers);
    end
    queue = parallel.pool.DataQueue;
    afterEach(queue, progress);
    parfor (k = 1:n, cfg.NumWorkers)
        [results{k}, message(k)] = run_one(task, stationIDs(k), inputs{k});
        send(queue, k);
    end
else
    for k = 1:n
        [results{k}, message(k)] = run_one(task, stationIDs(k), inputs{k});
        progress(k);
    end
end

failed = strlength(message) > 0;
errors = table(stationIDs(failed), message(failed), 'VariableNames', {'StationID', 'Message'});
if any(failed)
    warning('%d of %d stations failed. First message: %s', sum(failed), n, errors.Message(1));
end
end

function [result, message] = run_one(task, stationID, input)
result = [];
message = "";
try
    result = task(stationID, input);
catch problem
    message = string(problem.message);
end
end

function update = progress_printer(n)
done = 0;
step = ceil(n / 5);
clock = tic;
update = @count;
    function count(~)
        done = done + 1;
        if mod(done, step) == 0 || done == n
            fprintf('  %d of %d stations, %.1f min\n', done, n, toc(clock) / 60);
        end
    end
end
