clear;
clc;

% Select the study period
month = input('Enter the month (1-12): ');
year = input('Enter the year: ');

period = sprintf('%02d_%04d', month, year);
folder = ['data_' period];

% Define the project folder
project_folder = fileparts(mfilename('fullpath'));

% Import CAMS data
file_CAMS = fullfile(project_folder, folder, ...
    ['concentration_PM2.5_' period '.nc']);

% Display the file structure
ncdisp(file_CAMS);

%% Geographic selection

% Read geographic and temporal coordinates
lat = ncread(file_CAMS, 'lat');
lon = ncread(file_CAMS, 'lon');
time = ncread(file_CAMS, 'time');

% Define the geographic boundaries of the reduced area
lat_min = 42.45;
lat_max = 42.95;
lon_min = 22.95;
lon_max = 23.75;

% Numerical tolerance for geographic coordinates
tol = 1e-6;
% Select geographic points
idx_lat = find(lat >= lat_min-tol & lat <= lat_max+tol);
idx_lon = find(lon >= lon_min-tol & lon <= lon_max+tol);

% Extract reduced coordinates
lat_reduced = lat(idx_lat);
lon_reduced = lon(idx_lon);

% Extract PM2.5 concentrations around Sofia
pm2p5_reduced = ncread(file_CAMS, 'pm2p5', ...
    [idx_lon(1), idx_lat(1), 1], ...
    [length(idx_lon), length(idx_lat), length(time)]);

% Check the dimensions
size(pm2p5_reduced)

%% Save reduced CAMS data

% Define the output file
file_reduced = fullfile(project_folder, folder, ...
    ['PM2.5_concentration_reduced_' period '.nc']);

% Create variables
nccreate(file_reduced, 'lon', ...
    'Dimensions', {'lon', length(lon_reduced)});

nccreate(file_reduced, 'lat', ...
    'Dimensions', {'lat', length(lat_reduced)});

nccreate(file_reduced, 'time', ...
    'Dimensions', {'time', length(time)});

nccreate(file_reduced, 'pm2p5', ...
    'Dimensions', {'lon', length(lon_reduced), ...
                   'lat', length(lat_reduced), ...
                   'time', length(time)}, ...
    'Datatype', 'single');

% Write reduced data
ncwrite(file_reduced, 'lon', lon_reduced);
ncwrite(file_reduced, 'lat', lat_reduced);
ncwrite(file_reduced, 'time', time);
ncwrite(file_reduced, 'pm2p5', pm2p5_reduced);

% Preserve original units
ncwriteatt(file_reduced, 'time', 'units', ...
    ncreadatt(file_CAMS, 'time', 'units'));

ncwriteatt(file_reduced, 'pm2p5', 'units', ...
    ncreadatt(file_CAMS, 'pm2p5', 'units'));

ncwriteatt(file_reduced, 'lon', 'units', 'degrees_east');
ncwriteatt(file_reduced, 'lat', 'units', 'degrees_north');

% Check the reduced file
ncdisp(file_reduced);