% CMT Project - PM2.5 emissions in Sofia
% Calculation of the hourly emission flux q(t)
% Selected period for parameter calculations

function q = emission_rate(month, year, lat_north, lat_south, lon_west, lon_east, A_box)

%% 1. import emission files
project_folder = fileparts(mfilename('fullpath'));
folder = fullfile(project_folder, 'data', 'data_emissions');
folder_year = fullfile(folder, num2str(year));

% Select emission files for the chosen year
files = dir(fullfile(folder_year, ...
    sprintf('PM2_5_*_2026_GRID_%04d.txt', year)));

% Exclude the file containing total emissions
files = files(~contains({files.name}, 'PM2_5_NT_'));

% Check if emission files are available
if isempty(files)
    error('No emission files found for the selected year.');
end

% Display the selected files (optional)
% disp({files.name}');

%% 2. Calculate annual emissions for each sector

columns = {'ISO2', 'YEAR', 'SECTOR', 'POLLUTANT', ...
           'LONGITUDE', 'LATITUDE', 'UNIT', 'EMISSION'};

% Initialize vectors
E_annual = zeros(length(files), 1);
n_cells = zeros(length(files), 1);
sectors = strings(length(files), 1);

for i = 1:length(files)

    % Import the file
    filename = fullfile(folder_year, files(i).name);

    data = readtable(filename, ...
        'Delimiter', ';', ...
        'ReadVariableNames', false, ...
        'CommentStyle', '#');

    data.Properties.VariableNames = columns;

    % Select cells inside the Sofia box
    sofia = data(strcmp(data.ISO2, 'BG') & ...
        data.LATITUDE >= lat_south & ...
        data.LATITUDE <= lat_north & ...
        data.LONGITUDE >= lon_west & ...
        data.LONGITUDE <= lon_east, :);

    % Store results for each sector
    E_annual(i) = sum(sofia.EMISSION);
    n_cells(i) = height(sofia);
    sectors(i) = string(data.SECTOR{1});

end

%% 3. Display sector contributions

% Total annual emissions [Mg/year]
E_total = sum(E_annual);

% Percentage contribution of each sector [%]
contribution = 100 * E_annual / E_total;

% Create the results table
results = table(sectors, contribution);

% Sort sectors by decreasing contribution
results = sortrows(results, 'contribution', 'descend');

% Display the five largest emitting sectors
% disp(results(1:5, :));

%% 4. Apply EDGAR monthly temporal profiles

% Import EDGAR temporal profiles
file_profiles = fullfile(folder, 'EDGAR_temporal_profiles_r1.xlsx');

profiles = readtable(file_profiles, ...
    'Sheet', 'monthly temporal profiles', ...
    'Range', 'A2:Q35649', ...
    'VariableNamingRule', 'preserve');

% Extract the identification columns
regions = string(profiles.("Region/country"));
activities = string(profiles.("Activity sector description"));
profile_year = profiles.Year;

% Initialize uniform monthly emission profiles
f_monthly = ones(13,12) / 12;

% A - PublicPower
idx = regions == "16" & ...
      activities == "Energy industry" & ...
      profile_year == 2017 & ...
      abs(profiles.Jan - 0.08553) < 1e-6;

f_monthly(1,:) = profiles{idx, 6:17};

% C - OtherStationaryComb
idx = regions == "BGR" & ...
      activities == "Residential" & ...
      profile_year == 2022;

f_monthly(3,:) = profiles{idx, 6:17};

% E - Solvents
idx = regions == "16" & ...
      activities == "Other solvents use" & ...
      profile_year == 0;

f_monthly(5,:) = profiles{idx, 6:17};

% F - RoadTransport
idx = regions == "16" & ...
      activities == "Combustion emissions from road transport" & ...
      profile_year == 0;

f_monthly(6,:) = profiles{idx, 6:17};

% I - Offroad
idx = regions == "16" & ...
      activities == "Non-specified non-road transport" & ...
      profile_year == 0;

f_monthly(9,:) = profiles{idx, 6:17};

% Select emission fractions for the chosen month
f = f_monthly(:,month);

% Check sector order
expected_sectors = "N14 " + string(('A':'M')') + "_";

if numel(sectors) ~= 13 || ...
        ~all(startsWith(sectors, expected_sectors))
    error('Unexpected emission sector order.');
end

% Check monthly profiles
if any(~isfinite(f_monthly(:))) || ...
        any(abs(sum(f_monthly,2) - 1) > 1e-3)
    error('Invalid monthly emission profiles.');
end

% Calculate monthly emissions [Mg/month]
E_monthly = E_annual .* f;

% Total monthly emissions [Mg/month]
E_monthly_total = sum(E_monthly);

% Calculate monthly contribution of each sector [%]
contribution_monthly = 100 * E_monthly / E_monthly_total;

% Create the monthly results table
results_monthly = table(sectors, E_monthly, contribution_monthly, ...
    'VariableNames', {'Sector', 'Emissions_Mg', 'Contribution_percent'});

% Sort sectors by decreasing monthly contribution
results_monthly = sortrows(results_monthly, ...
                           'Contribution_percent', 'descend');

% Display the five largest emitting sectors
fprintf('\nMain emitting sectors for %02d/%04d:\n', month, year);
disp(results_monthly(1:5, :));

% Display the main contributing sector
fprintf('Main contributor: %s (%.2f %%)\n', ...
    results_monthly.Sector(1), ...
    results_monthly.Contribution_percent(1));

% Display total monthly emissions
fprintf('Total emissions for %02d/%04d: %.3f Mg\n', ...
    month, year, E_monthly_total);
%% 5. Calculate the mean monthly emission flux

% Convert emissions from Mg to kg
E_monthly_kg = E_monthly_total * 1000;

% Number of hours in the selected month
N_hours = eomday(year, month) * 24;

% Mean emission flux [kg/m²/h]
q_mean = E_monthly_kg / (A_box * N_hours);

fprintf('Mean emission flux: %.6e kg/m²/h\n', q_mean);


%% 6. Return the emission rate

% Assume constant hourly emissions within the selected month
q = q_mean * ones(N_hours, 1);

end