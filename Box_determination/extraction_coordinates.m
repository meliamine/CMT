clear;
clc;

%% 1. Define file paths

% Locate the project folder
project_folder = fileparts(mfilename('fullpath'));

% Define the data folder
data_folder = fullfile(project_folder, 'data_01_2024');

% Define file paths
file_CAMS = fullfile(data_folder, 'concentration_PM2.5_01_2024.nc');
file_ERA5 = fullfile(data_folder, 'vent_01_2024.nc');

%% 2. CAMS coordinates

% Extract geographical coordinates
lat_CAMS = ncread(file_CAMS, 'lat');
lon_CAMS = ncread(file_CAMS, 'lon');

% Select the extended geographical domain around Sofia,
% corresponding to the ERA5 download area
lat_CAMS = lat_CAMS(lat_CAMS >= 42.50 & lat_CAMS <= 43.00);
lon_CAMS = lon_CAMS(lon_CAMS >= 23.00 & lon_CAMS <= 23.75);

% Generate all combinations of latitude and longitude
[Lon_CAMS, Lat_CAMS] = meshgrid(lon_CAMS, lat_CAMS);

% Create a table
CAMS_coordinates = table(Lon_CAMS(:), Lat_CAMS(:), ...
    'VariableNames', {'Longitude', 'Latitude'});

% Export to CSV
writetable(CAMS_coordinates, ...
    fullfile(project_folder, 'CAMS_coordinates.csv'));

%% 3. ERA5 coordinates

% Extract geographical coordinates
lat_ERA5 = ncread(file_ERA5, 'latitude');
lon_ERA5 = ncread(file_ERA5, 'longitude');


% Generate all combinations of latitude and longitude
[Lon_ERA5, Lat_ERA5] = meshgrid(lon_ERA5, lat_ERA5);

% Create a table
ERA5_coordinates = table(Lon_ERA5(:), Lat_ERA5(:), ...
    'VariableNames', {'Longitude', 'Latitude'});

% Export to CSV
writetable(ERA5_coordinates, ...
    fullfile(project_folder, 'ERA5_coordinates.csv'));

%% 4. Verification

fprintf('Number of CAMS points: %d\n', height(CAMS_coordinates));
fprintf('Number of ERA5 points: %d\n', height(ERA5_coordinates));