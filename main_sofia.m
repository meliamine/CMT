% CMT Project - PM2.5 Sofia
clear;
clc;
close all;


%% Selection of the study period

% User inputs
month = input('Enter the month (1-12): ');
year = input('Enter the year: ');

% Validate inputs
if month < 1 || month > 12 || mod(month,1) ~= 0
    error('Invalid month. Enter an integer between 1 and 12.');
end

% Define the period and corresponding data folder
period = sprintf('%02d_%04d', month, year);
folder = fullfile('data', ['data_' period]);


%% 1. Geographic boundaries and box dimensions

% Geographic boundaries
lat_north = 42.85;  % [°]
lat_south = 42.60;  % [°]
lon_west = 23.10;   % [°]
lon_east = 23.60;   % [°]

% Box dimensions 
width_box_sofia = 40.76 * 10^3; % [m]
height_box_sofia = 27.8 * 10^3; % [m]

% Box area
A_box_sofia = width_box_sofia * height_box_sofia; % [m^2]

% Display box dimensions and area
fprintf('\nNorth-South length: %.2f km\n', height_box_sofia/1e3);
fprintf('East-West length: %.2f km\n', width_box_sofia/1e3);
fprintf('Box area: %.2f km²\n', A_box_sofia/1e6);


%% 2. Import the data for the selected period

% Locate the project folder
project_folder = fileparts(mfilename('fullpath'));

% Import wind data (ERA5)
file_vent = fullfile(project_folder, folder, ['vent_' period '.nc']);

u10 = ncread(file_vent, 'u10');  % [m/s]
v10 = ncread(file_vent, 'v10');  % [m/s]
lat_wind = ncread(file_vent, 'latitude');
lon_wind = ncread(file_vent, 'longitude');
time_wind = ncread(file_vent, 'valid_time');

% Import mixing layer height data (ERA5)
file_height = fullfile(project_folder, folder, ['hauteur_' period '.nc']);

blh = ncread(file_height, 'blh');  % [m]
lat_height = ncread(file_height, 'latitude');
lon_height = ncread(file_height, 'longitude');
time_height = ncread(file_height, 'valid_time');

% Import temperature data (ERA5)
file_temperature = fullfile(project_folder, folder, ['temperature_' period '.nc']);

t2m = ncread(file_temperature, 't2m');  % [K]
lat_temperature = ncread(file_temperature, 'latitude');
lon_temperature = ncread(file_temperature, 'longitude');
time_temperature = ncread(file_temperature, 'valid_time');

% Import PM2.5 concentration data (CAMS)
file_concentration_PM_25 = fullfile(project_folder, folder, ['PM2.5_concentration_reduced_' period '.nc']);

pm2p5 = ncread(file_concentration_PM_25, 'pm2p5'); % [kg/m^3]
lat_concentration = ncread(file_concentration_PM_25, 'lat');
lon_concentration = ncread(file_concentration_PM_25, 'lon');
time_concentration = ncread(file_concentration_PM_25, 'time');


%% 3. Data processing 

% 3.1. Temporal consistency
% Convert ERA5 timestamps from Unix seconds to datetime
time_wind = datetime(1970,1,1) + seconds(double(time_wind));   
time_height = datetime(1970,1,1) + seconds(double(time_height));
time_temperature = datetime(1970,1,1) + seconds(double(time_temperature));

% Check the CAMS time reference for each new study period
ncreadatt(file_concentration_PM_25, 'time', 'units');

% Convert CAMS timestamps from hours to datetime
% Adjust the reference date if necessary
time_concentration = datetime(year,month,1) + hours(time_concentration);

% Check temporal consistency between datasets
if ~isequal(time_wind, time_height) || ...
   ~isequal(time_wind, time_temperature) || ...
   ~isequal(time_wind, time_concentration)

    error('Temporal inconsistency between datasets.');
end

% 3.2. Geographic selection inside the box
% Wind
idx_lat_wind = find(lat_wind >= lat_south & lat_wind <= lat_north);
idx_lon_wind = find(lon_wind >= lon_west & lon_wind <= lon_east);

u10_box = u10(idx_lon_wind, idx_lat_wind, :);
v10_box = v10(idx_lon_wind, idx_lat_wind, :);

% Mixing layer height
idx_lat_height = find(lat_height >= lat_south & lat_height <= lat_north);
idx_lon_height = find(lon_height >= lon_west & lon_height <= lon_east);

blh_box = blh(idx_lon_height, idx_lat_height, :);

% Temperature
idx_lat_temperature = find(lat_temperature >= lat_south & lat_temperature <= lat_north);
idx_lon_temperature = find(lon_temperature >= lon_west & lon_temperature <= lon_east);

t2m_box = t2m(idx_lon_temperature, idx_lat_temperature, :);

% PM2.5 concentration
idx_lat_concentration = find(lat_concentration >= lat_south & lat_concentration <= lat_north);
idx_lon_concentration = find(lon_concentration >= lon_west & lon_concentration <= lon_east);

pm2p5_box = pm2p5(idx_lon_concentration, idx_lat_concentration, :);

% 3.3. Geographic selection outside the box
% Select PM2.5 grid points outside each boundary
idx_west_concentration_outside = find(lon_concentration < lon_west);
idx_east_concentration_outside = find(lon_concentration > lon_east);
idx_north_concentration_outside = find(lat_concentration > lat_north);
idx_south_concentration_outside = find(lat_concentration < lat_south);

% Extract PM2.5 concentrations outside the box
pm2p5_west = pm2p5(idx_west_concentration_outside, idx_lat_concentration, :);
pm2p5_east = pm2p5(idx_east_concentration_outside, idx_lat_concentration, :);
pm2p5_north = pm2p5(idx_lon_concentration, idx_north_concentration_outside, :);
pm2p5_south = pm2p5(idx_lon_concentration, idx_south_concentration_outside, :);


%% 4. Parameter calculations

% 4.1. Wind speed and direction
% Hourly spatial mean of wind components [m/s]
u10_box_mean = squeeze(mean(u10_box, [1 2]));
v10_box_mean = squeeze(mean(v10_box, [1 2]));

% Wind speed [m/s]
wind_speed = sqrt(u10_box_mean.^2 + v10_box_mean.^2);

% Meteorological wind direction [°]
wind_direction = mod(atan2d(-u10_box_mean, -v10_box_mean), 360);

% 4.2. Mixing layer height H(t)
% Hourly spatial mean of mixing layer height [m]
H = squeeze(mean(blh_box, [1 2]));

% 4.3. Temperature T(t)
% Hourly spatial mean of temperature [K]
T = squeeze(mean(t2m_box, [1 2]));

% Temperature [°C]
T_celsius = T - 273.15;

% 4.4. PM2.5 concentration C_i(t)
% Hourly spatial mean of PM2.5 concentration [µg/m³]
C_i_ug = squeeze(mean(pm2p5_box, [1 2]));

% Convert concentration to SI units [kg/m³]
C_i = C_i_ug * 1e-9;

% 4.5. Incoming background concentration C_i0(t)
% Mean PM2.5 concentrations outside each boundary [kg/m³]
C_west  = squeeze(mean(pm2p5_west, [1 2])) * 1e-9;
C_east  = squeeze(mean(pm2p5_east, [1 2])) * 1e-9;
C_north = squeeze(mean(pm2p5_north, [1 2])) * 1e-9;
C_south = squeeze(mean(pm2p5_south, [1 2])) * 1e-9;

% Incoming airflow weights per unit mixing height [m²/s]
w_west  = max(u10_box_mean, 0) * height_box_sofia;
w_east  = max(-u10_box_mean, 0) * height_box_sofia;
w_south = max(v10_box_mean, 0) * width_box_sofia;
w_north = max(-v10_box_mean, 0) * width_box_sofia;

w_total = w_west + w_east + w_south + w_north;

% Weighted incoming PM2.5 concentration [kg/m³]
C_i0 = (w_west .* C_west + w_east .* C_east + w_south .* C_south + w_north .* C_north)./ w_total;

% Handle hours without wind
C_i0(w_total == 0) = C_i(w_total == 0);

% 4.6. Characteristic box length [m]
delta_x = (width_box_sofia + height_box_sofia) / 2;

% 4.7. Dry deposition velocity [m/s]
vd = 0.0018;

% 4.8. Emission flux
% Calculate the emission flux for the selected period [kg/m²/h]
q = emission_rate(month, year, lat_north, lat_south, lon_west, lon_east, A_box_sofia);

% Convert emission flux to SI units [kg/m²/s]
qi = q / 3600;


%% 5. Estimation of Ri

% Create time vector [s]
t = seconds(time_wind - time_wind(1));

% Convert variables to double precision and column vectors
C_i = double(C_i(:));
qi = double(qi(:));
H = double(H(:));
C_i0 = double(C_i0(:));
wind_speed = double(wind_speed(:));
t = double(t(:));

% Smooth PM2.5 concentrations using a Savitzky-Golay filter
c_smooth = smoothdata(C_i, 'sgolay', 11);

% Calculate Ri [kg/m3/s]
Ri = equadiff_mex(c_smooth, qi, H, vd, C_i0, wind_speed, delta_x, t);

% Convert Ri for analysis and visualization
Ri_ug = Ri * 1e9;           % [µg/m³/s]
Ri_hour = Ri * 1e9 * 3600;  % [µg/m³/h]


%% 6. Analysis of Ri

% Analysis 1: Order of magnitude of the model terms [kg/m³/s]
emission = qi ./ H;
deposition = vd .* C_i ./ H;
transport = wind_speed ./ delta_x .* (C_i0 - C_i);

fprintf('\nEmission:   %.3e µg/m³/s\n', mean(abs(emission))*1e9);
fprintf('Deposition: %.3e µg/m³/s\n', mean(abs(deposition))*1e9);
fprintf('Transport:  %.3e µg/m³/s\n', mean(abs(transport))*1e9);
fprintf('Ri:         %.3e µg/m³/s\n', mean(abs(Ri))*1e9);

% Analysis 2: Temporal evolution of Ri over the month
t_Ri = t(1:end-1);

figure;
subplot(2,1,1);
plot(t_Ri/86400, Ri_ug, 'LineWidth', 1.5);
xlabel('Time [days]');
ylabel('Ri [µg/m³/s]');
title('Temporal evolution of Ri');
yline(0, '--k');
grid on;

% Analysis 3: Mean diurnal profile of Ri
hour_of_day = mod(floor(t_Ri/3600), 24);

Ri_mean = zeros(24,1);

for h = 0:23
    Ri_mean(h+1) = mean(Ri(hour_of_day == h));
end

subplot(2,1,2);
plot(0:23, Ri_mean*1e9, '-o', 'LineWidth', 1.5);
xlabel('Hour of the day [h]');
ylabel('Mean Ri [µg/m³/s]');
title('Mean diurnal profile of Ri');
xticks(0:23);
xlim([0 23]);
yline(0, '--k');
grid on;

sgtitle(['Temporal analysis of Ri - ' period], ...
        'Interpreter', 'none');

% Analysis 4: Relationship between Ri and temperature
% Align temperature with Ri
T_Ri = T_celsius(1:end-1);

% correlation coefficient
R_RT = corrcoef(T_Ri(:), Ri(:), 'Rows', 'complete');
r_RT = R_RT(1,2);

fprintf('\nCorrelation between Ri and temperature: %.3f\n', r_RT);


%% 7. Analysis of our parameters vs time

% Calculation of mean diurnal profiles
H_diurnal = mean(reshape(H, 24, []), 2);
C_i_diurnal = mean(reshape(C_i_ug, 24, []), 2);

hours = 0:23;

figure;

% 7.1. Mixing layer height vs time
subplot(2,2,1);
plot(t/86400, H, '-', 'LineWidth', 1.5);
ylabel('H [m]');
title('H vs Time');
yline(0, '--k');
grid on;

% 7.2. Mean diurnal profile of H
subplot(2,2,2);
plot(hours, H_diurnal, '-o', 'LineWidth', 1.5);
ylabel('Mean H [m]');
title('Mean diurnal profile of H');
xticks(0:2:23);
xlim([0 23]);
grid on;

% 7.3. PM2.5 concentration vs time
subplot(2,2,3);
plot(t/86400, C_i_ug, '-', 'LineWidth', 1.5);
xlabel('Time [days]');
ylabel('PM_{2.5} [\mug/m^3]');
title('PM2.5 concentration vs Time');
yline(0, '--k');
grid on;

% 7.4. Mean diurnal profile of PM2.5 concentration
subplot(2,2,4);
plot(hours, C_i_diurnal, '-o', 'LineWidth', 1.5);
xlabel('Hour of the day [h]');
ylabel('Mean PM_{2.5} [\mug/m^3]');
title('Mean diurnal profile of PM2.5');
xticks(0:2:23);
xlim([0 23]);
grid on;

sgtitle(['Temporal analysis of H and PM2.5 - ' period], 'Interpreter', 'none');


%% 8. Relationship between temperature, H and PM2.5 concentrations

figure;

% 8.1. Relationship between mixing layer height and temperature
subplot(2,1,1);
scatter(T_celsius, H, 15, 'filled');
hold on;

% Linear regression
p_HT = polyfit(T_celsius(:), H(:), 1);
T_fit = linspace(min(T_celsius), max(T_celsius), 100);
H_fit = polyval(p_HT, T_fit);

plot(T_fit, H_fit, 'r-', 'LineWidth', 2);

% Correlation coefficient
R_HT = corrcoef(T_celsius(:), H(:), 'Rows', 'complete');
r_HT = R_HT(1,2);

ylabel('Mixing layer height [m]');
title('H vs Temperature');
legend('ERA5 data', sprintf('Linear fit (r = %.3f)', r_HT), ...
       'Location', 'best');
ylim([0 inf]);
grid on;

fprintf('\nCorrelation between H and temperature: %.3f\n', r_HT);

% 8.2. Relationship between PM2.5 concentration and temperature
subplot(2,1,2);
scatter(T_celsius, C_i*1e9, 15, 'filled');
hold on;

% Linear regression
p_CT = polyfit(T_celsius(:), C_i(:)*1e9, 1);
C_fit = polyval(p_CT, T_fit);

plot(T_fit, C_fit, 'r-', 'LineWidth', 2);

% Correlation coefficient
R_CT = corrcoef(T_celsius(:), C_i(:), 'Rows', 'complete');
r_CT = R_CT(1,2);

xlabel('Temperature [°C]');
ylabel('PM2.5 concentration [µg/m³]');
title('PM2.5 vs Temperature');
legend('CAMS data', sprintf('Linear fit (r = %.3f)', r_CT), ...
       'Location', 'best');
ylim([0 inf]);
grid on;

fprintf('\nCorrelation between PM2.5 and temperature: %.3f\n', r_CT);

sgtitle(['Influence of temperature on H and PM2.5 - ' period], ...
        'Interpreter', 'none');


%% 9. Analysis of individual contributions to Ri

% Calculation of the individual contributions to Ri [kg/m³/s]
dH_dt = diff(H(:)) ./ diff(t(:));
n = length(t) - 1;

T1 = diff(c_smooth) ./ diff(t);                       % Concentration variation
T2 = -qi(1:n) ./ H(1:n);                              % Emissions
T3 = -C_i0(1:n) .* wind_speed(1:n) ./ delta_x;        % Incoming transport
T4 = vd .* c_smooth(1:n) ./ H(1:n);                   % Dry deposition
T5 = wind_speed(1:n) .* c_smooth(1:n) ./ delta_x;     % Outgoing transport
T6 = c_smooth(1:n) .* dH_dt ./ H(1:n);                % Mixing layer height variation

% Time vector [days] and period selection
time_days = t(1:n) ./ 86400;
idx = (time_days >= 0) & (time_days <= 31);

% Plot individual contributions [µg/m³/s]
figure;

plot(time_days(idx), T1(idx)*1e9, 'LineWidth', 1.2);
hold on;
plot(time_days(idx), T2(idx)*1e9, 'LineWidth', 1.2);
plot(time_days(idx), T3(idx)*1e9, 'LineWidth', 1.2);
plot(time_days(idx), T4(idx)*1e9, 'LineWidth', 1.2);
plot(time_days(idx), T5(idx)*1e9, 'LineWidth', 1.2);
plot(time_days(idx), T6(idx)*1e9, 'LineWidth', 1.2);

yline(0, '--k');

legend('dc/dt', '-q/H', '-c0*u/deltaX', 'vd*c/H', 'u*c/deltaX', 'c*dHdt/H', 'Location', 'best');

xlabel('Time [days]');
ylabel('Contribution [\mug/m^3/s]');
title(['Individual contributions to Ri - ' period], 'Interpreter', 'none');

grid on;
hold off;


%% 10. Simulation of PM2.5 concentrations

% Initial conditions and concentration limits
C_i_max = max(C_i); 
C_i_min = min(C_i);
c_init = C_i(1);

% Numerical simulation
C_simulated = simulation_mex(c_init, Ri, qi, H, vd, C_i0, wind_speed, delta_x, t);

% Store simulated concentrations before clipping
C_simulated_raw = C_simulated;
% Convert simulated concentrations to µg/m³
C_simulated_raw_ug = C_simulated_raw * 1e9;

% Restrict simulated concentrations to the monthly CAMS range
C_simulated(C_simulated > C_i_max) = C_i_max;
C_simulated(C_simulated < C_i_min) = C_i_min;

% Convert simulated concentrations to µg/m³
C_simulated_ug = C_simulated * 1e9;

% Plot: CAMS vs simulated concentrations in time [days]
time_days = t / 86400;

figure;
plot(time_days, C_i_ug, 'b-', 'LineWidth', 1.5);
hold on;
plot(time_days, C_simulated_ug, 'r--', 'LineWidth', 1.5);
grid on;

xlabel('Time [days]');
ylabel('PM_{2.5} concentration (\mug/m^3)');
title(['Observed (CAMS data) vs simulated PM_{2.5} concentrations - ' strrep(period, '_', '/')]);
legend('CAMS concentration', 'Simulated concentration', 'Location', 'best');
xticks(0:1:ceil(max(time_days)));

% Evaluation of simulation performance
% Correlation coefficient
R = corrcoef(C_i_ug, C_simulated_ug);
r = R(1,2);

subtitle(sprintf('Correlation between observed and simulated PM2.5 concentrations: r = %.3f', r));

% Mean Absolute Percentage Error (MAPE) [%]
MAPE = mean(abs((C_simulated_ug - C_i_ug) ./ C_i_ug)) * 100;

fprintf('\nThe simulated concentrations deviate on average by %.2f %% from the CAMS concentrations.\n', MAPE);


%% 11. Emission reduction scenarios

% 11.1. Define the emission reduction scenario
% User-defined emission reduction [%]
reduction = input('Enter the emission reduction to apply (0-100 %): ');

if reduction < 0 || reduction > 100
    error('Emission reduction must be between 0 and 100%%.');
end

% Apply the reduction factor to the reference emission flux
qi_reduced = qi * (1 - reduction/100);

% 11.2. Simulate PM2.5 concentrations with reduced emissions
% Only the emission flux is modified.
% All other model parameters, including Ri, remain unchanged.
C_reduced = simulation_mex(c_init, Ri, qi_reduced, H, vd, C_i0, wind_speed, delta_x, t);

% Restrict reduced concentrations to the monthly CAMS range
C_reduced(C_reduced > C_i_max) = C_i_max;
C_reduced(C_reduced < C_i_min) = C_i_min;

% Convert concentrations from kg/m³ to µg/m³
C_reduced_ug = C_reduced * 1e9;

% 11.3. Evaluate the reduction in monthly mean concentrations
% Monthly mean concentrations [µg/m³]
C_mean_reference = mean(C_simulated_ug);
C_mean_reduced = mean(C_reduced_ug);

% Relative reduction in PM2.5 concentrations [%]
concentration_reduction = ...
    (1 - C_mean_reduced/C_mean_reference) * 100;

fprintf('\n--- Emission reduction scenario ---\n');
fprintf('Emission reduction: %.1f %%\n', reduction);
fprintf('Reference mean concentration: %.2f µg/m³\n', C_mean_reference);
fprintf('Reduced mean concentration: %.2f µg/m³\n', C_mean_reduced);
fprintf('Concentration reduction: %.2f %%\n', concentration_reduction);

% Plot: Reference simulation vs reduced-emission simulation
figure;
plot(t/86400, C_simulated_ug, 'b-', 'LineWidth', 1.5);
hold on;
plot(t/86400, C_reduced_ug, 'r--', 'LineWidth', 1.5);

xlabel('Time [days]');
ylabel('PM_{2.5} concentration [\mug/m^3]');
title(['Reference vs reduced PM_{2.5} concentrations - ' period], ...
      'Interpreter', 'none');
legend('Reference simulation', ...
       sprintf('Reduced-emission simulation (%.1f %%)', reduction), ...
       'Location', 'best');
grid on;

% 11.4. Evaluate exceedances of the WHO daily guideline
% WHO daily air quality guideline [µg/m^3]
WHO_limit = 15;

% Calculate daily mean concentrations from hourly values
C_daily_reference_CAMS = mean(reshape(C_i_ug, 24, []), 1);
C_daily_reference_simulated = mean(reshape(C_simulated_ug, 24, []), 1);
C_daily_reference_reduction = mean(reshape(C_reduced_ug, 24, []), 1);

% Count days exceeding the WHO daily guideline
days_reference_CAMS = sum(C_daily_reference_CAMS> WHO_limit);
days_reference_simulated = sum(C_daily_reference_simulated > WHO_limit);
days_reference_reduction = sum(C_daily_reference_reduction > WHO_limit);

% Display the results
fprintf('\n--- WHO daily guideline exceedances ---\n');
fprintf('CAMS data: %d days\n', days_reference_CAMS);
fprintf('Reference simulation: %d days\n', days_reference_simulated);
fprintf('Emission reduction scenario (%.1f %%): %d days\n', ...
        reduction, days_reference_reduction);


%% 12. Sensitivity analysis of dry deposition velocity

if strcmp(period, '01_2024')

    % 12.1. Import friction velocity (ERA5)
    file_friction_velocity = fullfile(project_folder, folder, ['friction_velocity_' period '.nc']);

    friction_velocity = ncread(file_friction_velocity, 'zust');
    lat_friction_velocity = ncread(file_friction_velocity, 'latitude');
    lon_friction_velocity = ncread(file_friction_velocity, 'longitude');

    % 12.2. Select grid points within the study domain
    idx_lat_friction_velocity = find(lat_friction_velocity >= lat_south & lat_friction_velocity <= lat_north);
    idx_lon_friction_velocity = find(lon_friction_velocity >= lon_west & lon_friction_velocity <= lon_east);

    friction_velocity_box = friction_velocity(idx_lon_friction_velocity, idx_lat_friction_velocity, :);

    % 12.3. Spatial mean of friction velocity [m/s]
    u_star = squeeze(mean(friction_velocity_box, [1 2], 'omitnan'));

    % 12.4. Calculate time-dependent dry deposition velocity [m/s]
    vg = 3.7e-5;  % Gravitational settling velocity [m/s]
    a1 = 0.0043;  % Empirical coefficient for urban surfaces

    vd_variable = double(vg + a1 .* u_star);

    % 12.5. Simulation with time-dependent deposition velocity
    Ri_variable = equadiffv2_mex(c_smooth, qi, H, vd_variable, C_i0, wind_speed, delta_x, t);

    C_sensitivity = simulationv2_mex(c_init, Ri_variable, qi, H, vd_variable, C_i0, wind_speed, delta_x, t);

    C_sensitivity_ug = C_sensitivity * 1e9;

    % 12.6. Comparison of simulated concentrations
    figure;
    hold on;

    plot(t/86400, C_simulated_raw_ug, 'b', 'LineWidth', 1.2);
    plot(t/86400, C_sensitivity_ug, '--g', 'LineWidth', 1.2);

    xlabel('Time [days]');
    ylabel('PM2.5 concentration [\mug/m^3]');

    title('Influence of time-dependent dry deposition velocity');

    legend(sprintf('Constant v_d = %.6f m/s', vd), ...
           'Time-dependent v_d', ...
           'Location', 'best');

    xlim([0 max(t)/86400]);

    grid on;
    hold off;

    % Mean concentrations
    mean_C_variable = mean(C_sensitivity_ug);
    mean_C_constant = mean(C_simulated_raw_ug);

    fprintf('Mean concentration (variable vd): %.2f µg/m³\n', mean_C_variable);
    fprintf('Mean concentration (constant vd): %.2f µg/m³\n', mean_C_constant);

end