function [x, y] = albers(latitude, longitude)
%ALBERS  Albers equal-area coordinates in km for the conterminous US.
%   Same projection as EPSG:5070 (GRS 80 ellipsoid, standard parallels 29.5 and
%   45.5 degrees, origin 23 N, 96 W). Written out here so that the figure does
%   not need the Mapping Toolbox. Formulas: Snyder (1987), USGS PP 1395, p. 101.

a = 6378.137;
f = 1 / 298.257222101;
e = sqrt(2 * f - f^2);
m = @(p) cosd(p) ./ sqrt(1 - (e * sind(p)).^2);
q = @(p) (1 - e^2) * (sind(p) ./ (1 - (e * sind(p)).^2) + atanh(e * sind(p)) / e);
n = (m(29.5)^2 - m(45.5)^2) / (q(45.5) - q(29.5));
c = m(29.5)^2 + n * q(29.5);
radius = @(p) a * sqrt(c - n * q(p)) / n;
angle = n * (longitude + 96);
x = radius(latitude) .* sind(angle);
y = radius(23) - radius(latitude) .* cosd(angle);
end
