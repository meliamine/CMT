% Projet CMT - PM2.5 Sofia
% Clean up the environnment of work
clear;
clc;
close all;

%% Selection of the study period

month = input('Enter the month (1-12): ');
year = input('Enter the year: ');

% Explication: 
% || = ou
% mod(month,1) ~= 0 --> Le mois n'est pas un nombre entier.
if month < 1 || month > 12 || mod(month,1) ~= 0
    error('Invalid month. Enter an integer between 1 and 12.');
end

period = sprintf('%02d_%04d', month, year);
folder = ['data_' period];

%% 1. Geographic boundaries and box dimensions

lat_north = 42.85;  % [°]
lat_south = 42.60;  % [°]

lon_west = 23.10;   % [°]
lon_east = 23.60;   % [°]

% Define the dimensions of our box
% Thanks to a website, we found:
width_box_sofia = 40.76 * 10^3; % [m]
height_box_sofia = 27.8 * 10^3; % [m]


fprintf('North-South length: %.2f m\n', height_box_sofia);
fprintf('East-West length: %.2f m\n', width_box_sofia);

% Area of the box
A_box_sofia = width_box_sofia * height_box_sofia; % [m^2]

fprintf('Area: %.2f m^2\n', A_box_sofia);

%% 2. Import the data for the selected period

% Format des fichiers data = NetCDF (.nc)
% Ce format stock en 3 dimensisions (lattitude, longitude, temps)
% ncdisp(file_name) --> Permet de visualiser la structure du fichier,
% pour après savoir comment attribuer des valeurs aux variables.
% nc.read(file_name) --> Permet d'extraire les valeurs d'une variable.

% Define the project folder
% mfilename('fullpath') -->  trouve le chemin du dossier dans lequel se trouve ce script MATLAB.
% fileparts(...) --> retire le nom du script pour ne conserver que le chemin du dossier
project_folder = fileparts(mfilename('fullpath'));

% Import: wind data
% fullfile() --> permet de construire le chemin complet vers ton fichier en
% assemblant le dossier principal et le sous dossier.
% Donc file_vent est le chemin d'accès au fichier et non ces valeurs.
file_vent = fullfile(project_folder, folder, ['vent_' period '.nc']);

% Define wind's variables 
u10 = ncread(file_vent, 'u10');
v10 = ncread(file_vent, 'v10');
lat_wind = ncread(file_vent, 'latitude');
lon_wind = ncread(file_vent, 'longitude');
time_wind = ncread(file_vent, 'valid_time');

% Import: mixing layer height data
file_height = fullfile(project_folder, folder, ['hauteur_' period '.nc']);

% Define height's variable
blh = ncread(file_height, 'blh');
lat_height = ncread(file_height, 'latitude');
lon_height = ncread(file_height, 'longitude');
time_height = ncread(file_height, 'valid_time');

% Import: temperature data
file_temperature = fullfile(project_folder, folder, ['temperature_' period '.nc']);

% Define temperature's variables
t2m = ncread(file_temperature, 't2m');
lat_temperature = ncread(file_temperature, 'latitude');
lon_temperature = ncread(file_temperature, 'longitude');
time_temperature = ncread(file_temperature, 'valid_time');

% Import: concentration data
file_concentration_PM_25 = fullfile(project_folder, folder, ['PM2.5_concentration_reduced_' period '.nc']);

% Define concentration's variables
pm2p5 = ncread(file_concentration_PM_25, 'pm2p5');
lat_concentration = ncread(file_concentration_PM_25, 'lat');
lon_concentration = ncread(file_concentration_PM_25, 'lon');
time_concentration = ncread(file_concentration_PM_25, 'time');

%% 3. Data processing 

% Convert ERA5 time in second to datetime
% Explication:
% Nos data n'ont pas été prise avec la même référence de temps initiale. 
% ERA5 additionne les secondes écoulées depuis le 1 janvier 1970. 
% CAMS additionne les heures écoulées depuis le 1 janvier 2024.
% Grâce à datetime(), on peut convertir ces deux représentations en dates identiques 
% pour pouvoir comparer et associer nos données.
% De base on a des int, on transforme en double. 
% Ensuite, datetime donne la valeur de référence du début des mesures. 
% Puis, on additionne les secondes mesurée à la date de référence pour avoir la vrai
% date en heur/jour/mois/années. Et on remplace par notre nouvelle valeure.
% !!! Les deux sources possèdent 744 valeurs temporelles, avec un pas de temps identique de 1 heure. 
% Seule leur représentation initiale du temps est différente.

time_wind = datetime(1970,1,1) + seconds(double(time_wind));   
time_height = datetime(1970,1,1) + seconds(double(time_height));
time_temperature = datetime(1970,1,1) + seconds(double(time_temperature));



% IMPORTANT: For each new period, check the time reference of the CAMS
% data using the following command:

ncreadatt(file_concentration_PM_25, 'time', 'units')

% Check whether the hours are counted from the first day of the month,
% the first day of the year, or another reference date.
% Adjust the reference date in datetime() below if necessary.

% Convert CAMS time from hours to datetime
time_concentration = datetime(year,month,1) + hours(time_concentration);


% Check temporal consistency
% Explication:
% La fonction isequal compare si les deux tableaux sont égaux.
% Si oui, elle renvoie 1, sinon 0.
% Cela permet d'arrêter le programme si les données ne correspondent pas aux mêmes heures.

if ~isequal(time_wind, time_height) || ...
   ~isequal(time_wind, time_temperature) || ...
   ~isequal(time_wind, time_concentration)

    error('Temporal inconsistency between datasets.');
end

% Geographic selection

% Select wind points inside the box
% Explication:
% La fonction find() récupère les indices des points qui respectent les conditions.
idx_lat_wind = find(lat_wind >= lat_south & lat_wind <= lat_north);
idx_lon_wind = find(lon_wind >= lon_west & lon_wind <= lon_east);

% Extract the corresponding wind data
% Explication:
% Le symbole : dans la troisième dimension permet de conserver toutes les données horaires de janvier 2024, 
% tout en sélectionnant uniquement les points géographiques situés à l'intérieur de notre boîte.
% Parce que le vent est un tableau 4x3x744, 
% avec 4 = longitude et 3 = latitudes et 744 = heures
% On va donc obtenir les valeurs de u10 et v10 dans un tableau 2x1x744

u10_box = u10(idx_lon_wind, idx_lat_wind, :);
v10_box = v10(idx_lon_wind, idx_lat_wind, :);

% Select mixing layer height inside the box
idx_lat_height = find(lat_height >= lat_south & lat_height <= lat_north);
idx_lon_height = find(lon_height >= lon_west & lon_height <= lon_east);

% Extract the corresponding mixing layer height data
blh_box = blh(idx_lon_height, idx_lat_height, :);

% Select temperature inside the box
idx_lat_temperature = find(lat_temperature >= lat_south & lat_temperature <= lat_north);
idx_lon_temperature = find(lon_temperature >= lon_west & lon_temperature <= lon_east);

% Extract the corresponding temperature data
t2m_box = t2m(idx_lon_temperature, idx_lat_temperature, :);

% Select the concentration of PM 2.5 inside the box
idx_lat_concentration = find(lat_concentration >= lat_south & lat_concentration <= lat_north);
idx_lon_concentration = find(lon_concentration >= lon_west & lon_concentration <= lon_east);

% Extract the corresponding concentration of PM 2.5 data
pm2p5_box = pm2p5(idx_lon_concentration, idx_lat_concentration, :);

% Select PM2.5 points outside each boundary
%Explication:
% Pour avoir la concentration entrant dans notre boite, on a besoin d'avoir
% les concentration de PM 2.5 en tenant compte de la direction du vent.
% Exemple: Si le vent vient de l'Ouest, nous utilisons les concentrations à l'Ouest de la boîte. 
idx_west_concentration_outside = find(lon_concentration < lon_west);
idx_east_concentration_outside = find(lon_concentration > lon_east);
idx_north_concentration_outside = find(lat_concentration > lat_north);
idx_south_concentration_outside = find(lat_concentration < lat_south);


% Extract the corresponding PM2.5 concentration data
pm2p5_west = pm2p5(idx_west_concentration_outside, idx_lat_concentration, :);
pm2p5_east = pm2p5(idx_east_concentration_outside, idx_lat_concentration, :);

pm2p5_north = pm2p5(idx_lon_concentration, idx_north_concentration_outside, :);
pm2p5_south = pm2p5(idx_lon_concentration, idx_south_concentration_outside, :);

%% 4. Parameter calculations

% Wind speed and direction u(t)

% Calculate the hourly spatial mean of wind components
% Explication:
% mean(..., [1 2])calcule la moyenne selon les dimensions longitude et latitude.
% squeeze() supprime les dimensions de taille 1.
% Parce qu'après avoir calculé la moyenne spatiale, 
% les dimensions longitude et latitude ne sont plus utiles pour notre modèle.
% On obtient donc deux vecteurs de dimensions 744x1.
u10_box_mean = squeeze(mean(u10_box, [1 2]));
v10_box_mean = squeeze(mean(v10_box, [1 2]));

% Calculate wind speed [m/s]
% Explication: 
% Le symbole .^2 permet de mettre au carré chaque valeur du vecteur individuellement.
wind_speed = sqrt(u10_box_mean.^2 + v10_box_mean.^2);

% Calculate meteorological wind direction [degrees] useful for the incoming
% concentration of PM 2.5
% Explication:
% Les composantes u10 et v10 indiquent vers où se déplace le vent. 
% Cependant, en météorologie, on indique la direction d'où vient le vent.
% C'est pour ça qu'on met un moins devant u10 et v10.
% atan2d() calcule l'angle à partir des deux composantes du vecteur, directement en degrés.
% Cette fonction retourne  un angle compris entre −180° et 180°.
% La fonction mod() permet de convertir cet angle pour qu'il soit compris entre 0° et 360°
wind_direction = mod(atan2d(-u10_box_mean, -v10_box_mean), 360);


% Mixing layer height H(t) 

% Calculate the hourly spatial mean of the boundary layer height [m]

% Explication: 
% On calcul la moyenne entre les deux points ERA5 situés dans notre boîte.
% Hypothèse du modèle : nous considérons la hauteur moyenne des deux points 
% ERA5 comme représentative de toute notre boîte.
% J'ai nomé H = hauteur moyenne dans la box, qu'on pourra utilisé pour l'équation.
H = squeeze(mean(blh_box, [1 2]));


% Temperature T(t)

% Calculate the hourly spatial mean of temperature [K]
T = squeeze(mean(t2m_box, [1 2]));

% Convert temperature from Kelvin to Celsius [°C]
% Explication
% Avoir T en celsius peut être plus simple pour les graphiques.
T_celsius = T - 273.15;


% PM2.5 concentration C_i

% Calculate the hourly spatial mean of PM2.5 concentration [µg/m3]
% Explication
% Cette fois la moyenne ce fait sur les 15 points à l'interieur de notre boite.
% Hypothèse du modèle : nous considérons que la moyenne arithmétique des 15 points
% est représentative de la concentration dans l'ensemble de notre boîte.
C_i = squeeze(mean(pm2p5_box, [1 2]));
C_i = C_i * 1e-9; % Conversion from µg/m³ to kg/m³

% Conversion from kg/m3 to µg/m3
C_i_ug = C_i * 1e9;

% Background concentration C_i0
% Explication: Nous avons déjà sélectionné les points extérieurs à notre boîte. 
% Il faut maintenant calculer leur moyenne spatiale pour chaque heure.
% Calculate hourly mean PM2.5 concentrations outside the box [kg/m3]
C_west = squeeze(mean(pm2p5_west, [1 2]))* 1e-9;
C_east = squeeze(mean(pm2p5_east, [1 2]))* 1e-9;
C_north = squeeze(mean(pm2p5_north, [1 2]))* 1e-9;
C_south = squeeze(mean(pm2p5_south, [1 2]))* 1e-9;

% Calculate incoming air flow weights [m^2/s]
w_west = max(u10_box_mean, 0) * height_box_sofia;
w_east = max(-u10_box_mean, 0) * height_box_sofia;

w_south = max(v10_box_mean, 0) * width_box_sofia;
w_north = max(-v10_box_mean, 0) * width_box_sofia;

% Calculate incoming PM2.5 concentration [kg/m3]
w_total = w_west + w_east + w_south + w_north;

C_i0 = (w_west .* C_west + w_east .* C_east ...
    + w_south .* C_south + w_north .* C_north) ...
    ./ w_total;

% Handle hours without wind
C_i0(w_total == 0) = C_i(w_total == 0);


% Effective box length delta_x

% Define the characteristic box length [m]
% Nous supposons une longueur caractéristique constante, indépendante de la direction du vent.
delta_x = (width_box_sofia + height_box_sofia) / 2;

% Dry deposition velocity vd [m/s]
vd = 0.0018;


% Emission rate q(t)

% Calculate the hourly emission flux for the selected period [kg/m²/h]
q = emission_rate(month, year, lat_north, lat_south, lon_west, lon_east, A_box_sofia);

% Convert emission rate to kg/m²/s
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

c_smooth = smoothdata(C_i, 'sgolay', 11);

% lissage de H
% H_smooth = smoothdata(H, 'sgolay', 11);
% dHdt_smooth = fnval(fnder(sp, 1), time_s);
for j = 244:248
    fprintf('j=%d | c=%e | c_next=%e\n', ...
        j, C_i(j), C_i(j+1));
end

id = 246;

fprintf('c      = %.12e\n', C_i(id));
fprintf('c_next = %.12e\n', C_i(id+1));
fprintf('q      = %.12e\n', qi(id));
fprintf('H      = %.12e\n', H(id));
fprintf('c0     = %.12e\n', C_i0(id));
fprintf('u      = %.12e\n', wind_speed(id));

Hs = smoothdata(H, 'sgolay', 11);

fprintf('Hs MATLAB = %.12e\n', Hs(246));
fprintf('Hs MATLAB précédent = %.12e\n', Hs(245));

% Calculate Ri [kg/m3/s]
Ri = equadiff_mex(c_smooth, qi, H, vd, C_i0, wind_speed, delta_x, t);

% Unit conversion
Ri_ug = Ri * 1e9;
Ri_hour = Ri * 1e9 * 3600;



%% 6. Analysis of Ri

% Analysis 1: Order of magnitude
emission = qi ./ H;
deposition = vd .* C_i ./ H;
transport = wind_speed ./ delta_x .* (C_i0 - C_i);

fprintf('Emission : %.3e\n', mean(abs(emission)));
fprintf('Deposition : %.3e\n', mean(abs(deposition)));
fprintf('Transport : %.3e\n', mean(abs(transport)));
fprintf('Ri : %.3e\n', mean(abs(Ri)));

% Analysis 2: Temporal evolution of Ri over the month
t_Ri = t(1:end-1);

figure;

subplot(2,1,1);
plot(t_Ri/86400, Ri*1e9, 'LineWidth', 1.5);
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

% Common title
sgtitle(['Temporal analysis of Ri - ' period], ...
        'Interpreter', 'none');

% Analysis 4: Relationship between Ri and temperature

% Align temperature with Ri
T_Ri = T_celsius(1:end-1);

% Pearson correlation coefficient
R = corrcoef(T_Ri(:), Ri(:), 'Rows', 'complete');
r = R(1,2);

fprintf('Correlation between Ri and temperature: %.3f\n', r);

%% 7. Analysis of our parameters vs time

% Calculation of mean diurnal profiles
H_diurnal = mean(reshape(H, 24, []), 2);
C_i_diurnal = mean(reshape(C_i_ug, 24, []), 2);

hours = 0:23;

figure;

% 1. Mixing layer height vs time
subplot(2,2,1);
plot(t/86400, H, '-', 'LineWidth', 1.5);
ylabel('H [m]');
title('H vs Time');
yline(0, '--k');
grid on;

% 2. Mean diurnal profile of H
subplot(2,2,2);
plot(hours, H_diurnal, '-o', 'LineWidth', 1.5);
ylabel('Mean H [m]');
title('Mean diurnal profile of H');
xticks(0:2:23);
xlim([0 23]);
grid on;

% 3. PM2.5 concentration vs time
subplot(2,2,3);
plot(t/86400, C_i_ug, '-', 'LineWidth', 1.5);
xlabel('Time [days]');
ylabel('PM_{2.5} [\mug/m^3]');
title('PM2.5 concentration vs Time');
yline(0, '--k');
grid on;

% 4. Mean diurnal profile of PM2.5 concentration
subplot(2,2,4);
plot(hours, C_i_diurnal, '-o', 'LineWidth', 1.5);
xlabel('Hour of the day [h]');
ylabel('Mean PM_{2.5} [\mug/m^3]');
title('Mean diurnal profile of PM2.5');
xticks(0:2:23);
xlim([0 23]);
grid on;

% Common title
sgtitle(['Temporal analysis of H and PM2.5 - ' period], ...
        'Interpreter', 'none');

%% 8. Analysis of our parameters vs temperature
% Analysis of H and PM2.5 concentrations vs temperature

figure;

% 1. Relationship between mixing layer height and temperature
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

fprintf('Correlation between H and temperature: %.3f\n', r_HT);

% 2. Relationship between PM2.5 concentration and temperature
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

fprintf('Correlation between PM2.5 and temperature: %.3f\n', r_CT);

% Common title
sgtitle(['Influence of temperature on H and PM2.5 - ' period], ...
        'Interpreter', 'none');


%% Calcul des différentes contributions de Ri

% Numerical derivation of H
dH_dt = diff(H(:)) ./ diff(t(:));

% Nombre d'intervalles
n = length(t) - 1;

% Contribution de la variation de concentration
T1 = diff(c_smooth) ./ diff(t);

% Autres contributions
T2 = -qi(1:n) ./ H(1:n);

T3 = -C_i0(1:n) .* wind_speed(1:n) ./ delta_x;

T4 = vd .* c_smooth(1:n) ./ H(1:n);

T5 = wind_speed(1:n) .* c_smooth(1:n) ./ delta_x;

T6 = c_smooth(1:n) .* dH_dt(1:n) ./ H(1:n);

%% Temps associé à chaque intervalle (en jours)
time_days = t(1:n) ./ 86400;

%% Sélection de la période entre les jours 9 et 11
idx = (time_days >= 3) & (time_days <= 8);

%% Tracé des contributions
figure;

plot(time_days(idx), T1(idx), 'LineWidth', 1.2);
hold on;
plot(time_days(idx), T2(idx), 'LineWidth', 1.2);
plot(time_days(idx), T3(idx), 'LineWidth', 1.2);
plot(time_days(idx), T4(idx), 'LineWidth', 1.2);
plot(time_days(idx), T5(idx), 'LineWidth', 1.2);
plot(time_days(idx), T6(idx), 'LineWidth', 1.2);

yline(0, '--k');

legend('dc/dt', '-q/H', '-c0*u/deltaX', ...
       'vd*c/H', 'u*c/deltaX', 'c*dHdt/H', ...
       'Location', 'best');

xlabel('Time [days]');
ylabel('Contribution [\mug/m^3/s]');
title('Individual contributions to R_i (days 9-11)');

grid on;
hold off;

% Pearson correlation coefficient
R_HT = corrcoef(T_celsius(:), H(:), 'Rows', 'complete');
r_HT = R_HT(1,2);

fprintf('Correlation between H and temperature: %.3f\n', r_HT);


%% 9. Simulation of PM2.5 concentrations

% Initial conditions
C_i_max = max(C_i); 
C_i_min = min(C_i);
c_init = C_i(1);
t_init = 0;

C_simulated = simulation_mex(c_init, Ri, qi, H, vd, C_i0, wind_speed, delta_x, t);

% Limit simulated concentrations to the monthly maximum 
% to avoid abnormal values caused by our model.
for i = 1:length(C_simulated)
    if C_simulated(i) > C_i_max
        C_simulated(i) = C_i_max;
    end
    if C_simulated(i) < C_i_min
        C_simulated(i) = C_i_min;
    end
end

% Comparison between observed and simulated PM2.5 concentrations
% Conversion from kg/m3 to µg/m3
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

% Correlation coefficient
R = corrcoef(C_i_ug, C_simulated_ug);
r = R(1,2);
% Display correlation coefficient on the graph
subtitle(sprintf('Correlation between observed and simulated PM2.5 concentrations: r = %.3f', r));

% Mean Absolute Percentage Error (MAPE) [%]
MAPE = mean(abs((C_simulated_ug - C_i_ug) ./ C_i_ug)) * 100;

fprintf('The simulated concentrations deviate on average by %.2f %% from the CAMS concentrations.\n', MAPE);


%% 10. Emission reduction scenarios

% Emission reduction [%]
reduction = input('Enter the emission reduction to apply (0-100 %): ');

% Reduced emission rate
qi_reduced = qi * (1 - reduction/100);

% Simulation with reduced emissions
C_reduced = simulation_mex(c_init, Ri, qi_reduced, H, vd, ...
    C_i0, wind_speed, delta_x, t);

% Conversion to µg/m^3
C_reduced_ug = C_reduced * 1e9;

% Comparison of monthly mean concentrations
C_mean_reference = mean(C_simulated_ug);
C_mean_reduced = mean(C_reduced_ug);

% Reduction in PM2.5 concentrations [%]
concentration_reduction = ...
    (1 - C_mean_reduced/C_mean_reference) * 100;

fprintf('Emission reduction: %.1f %%\n', reduction);
fprintf('Reference mean concentration: %.2f µg/m³\n', C_mean_reference);
fprintf('Reduced mean concentration: %.2f µg/m³\n', C_mean_reduced);
fprintf('Concentration reduction: %.2f %%\n', concentration_reduction);


% WHO daily air quality guideline [µg/m^3]
WHO_limit = 15;

% Daily mean PM2.5 concentrations for the data, the simulated and the
% reduction scenario
C_daily_reference_CAMS = mean(reshape(C_i_ug, 24, []), 1);
C_daily_reference_simulated = mean(reshape(C_simulated_ug, 24, []), 1);
C_daily_reference_reduction = mean(reshape(C_reduced_ug, 24, []), 1);

% Number of days exceeding the WHO guideline
days_reference_CAMS = sum(C_daily_reference_CAMS> WHO_limit);
days_reference_simulated = sum(C_daily_reference_simulated > WHO_limit);
days_reference_reduction = sum(C_daily_reference_reduction > WHO_limit);

fprintf('\nNumber of days exceeding the WHO daily PM2.5 guideline:\n');
fprintf('CAMS data: %d days\n', days_reference_CAMS);
fprintf('Reference simulation: %d days\n', days_reference_simulated);
fprintf('Emission reduction scenario (%.1f %%): %d days\n', reduction, days_reference_reduction);