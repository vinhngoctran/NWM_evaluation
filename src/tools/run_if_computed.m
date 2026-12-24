function run_if_computed(step, name)
%RUN_IF_COMPUTED  Run STEP, or print that NAME is left out if its scores are missing.
%   Other errors are not hidden.

try
    step();
catch problem
    if problem.identifier ~= "load_results:missing"
        rethrow(problem);
    end
    fprintf('%s left out. %s\n', name, problem.message);
end
end
