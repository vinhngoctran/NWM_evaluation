function make_figures(names, cfg)
%MAKE_FIGURES  Draw the figures from the scores saved by RUN_ANALYSIS.
%   make_figures                      all figures
%   make_figures("Figure_1")          one figure
%   make_figures(["Figure_3" "Figure_S6"])
%
%   PNG files (500 dpi) are written to the folder cfg.Figures. A figure is left
%   out, with a message, if its scores are not in cfg.Results.

if nargin < 2
    cfg = config;
end
figures = {
    "Figure_1",          @figure_1             % general performance
    "Figure_2",          @figure_2             % basin attributes and flow condition
    "Figure_3",          @figure_3             % flood peaks and flood detection
    "Figure_4",          @figure_4             % CNRFC and TVA (background maps: internet)
    "Figure_S1",         @figure_S1            % NWM versions and years
    "Figure_S2",         @figure_S2            % forecast locations
    "Figure_S3",         @figure_S3            % ecoregions
    "Figure_S4",         @figure_S4            % persistence benchmark
    "Figure_S5",         @figure_S5            % aridity
    "Figure_S6",         @figure_S6            % peak errors at 12 and 18 hours
    "Figure_S7",         @figure_S7            % PE and TPE example, floods against persistence
    "Figure_S8",         @figure_S8            % three floods of 2025
    "Response_Figure_1", @response_figure_1};  % letter: assimilation, dams, developed land
available = [figures{:, 1}];
if nargin < 1 || isempty(names)
    names = available;
end
assert(all(ismember(names, available)), 'Choose from: %s', strjoin(available, ', '));

for name = reshape(names, 1, [])
    draw = figures{available == name, 2};
    run_if_computed(@() draw(cfg), name);
end
end
