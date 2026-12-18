// CMT Project - Box determination 
#include <stdio.h>

int main(void)
{
    // Open the three CSV files
    FILE *file_CAMS = fopen("CAMS_coordinates.csv", "r");
    FILE *file_ERA5 = fopen("ERA5_coordinates.csv", "r");
    FILE *file_CEIP = fopen("data_01_2024/emissions_PM25_Sofia_2024.csv", "r");

    // Check if the files were opened correctly
    if (!file_CAMS || !file_ERA5 || !file_CEIP)
    {
        printf("Error opening files.\n");

        if (file_CAMS) fclose(file_CAMS);
        if (file_ERA5) fclose(file_ERA5);
        if (file_CEIP) fclose(file_CEIP);

        return 1;
    }

    // Declare variables
    char header[256];

    double lon_CAMS[1000], lat_CAMS[1000];
    double lon_ERA5[1000], lat_ERA5[1000];
    double lon_CEIP[1000], lat_CEIP[1000];
    double emission_CEIP[1000];

    double lat, lon, emission;

    int n_CAMS = 0;
    int n_ERA5 = 0;
    int n_CEIP = 0;

    // Read and store CAMS coordinates
    fgets(header, sizeof(header), file_CAMS);

    while (n_CAMS < 1000 &&
           fscanf(file_CAMS, "%lf,%lf",
                  &lon_CAMS[n_CAMS], &lat_CAMS[n_CAMS]) == 2)
    {
        n_CAMS++;
    }

    // Read and store ERA5 coordinates
    fgets(header, sizeof(header), file_ERA5);

    while (n_ERA5 < 1000 &&
           fscanf(file_ERA5, "%lf,%lf",
                  &lon_ERA5[n_ERA5], &lat_ERA5[n_ERA5]) == 2)
    {
        n_ERA5++;
    }

    // Read and store CEIP emissions
    fgets(header, sizeof(header), file_CEIP);

    while (n_CEIP < 1000 &&
           fscanf(file_CEIP, "%lf,%lf,%lf",
                  &lat, &lon, &emission) == 3)
    {
        // Select the extended geographical domain around Sofia
        if (lat >= 42.50 && lat <= 43.00 &&
            lon >= 23.00 && lon <= 23.75)
        {
            lat_CEIP[n_CEIP] = lat;
            lon_CEIP[n_CEIP] = lon;
            emission_CEIP[n_CEIP] = emission;
            n_CEIP++;
        }
    }

    // Display the number of geographical points
    printf("Number of CAMS points: %d\n", n_CAMS);
    printf("Number of ERA5 points: %d\n", n_ERA5);
    printf("Number of CEIP points: %d\n", n_CEIP);

    // Define the geographical domain
    double lat_min = 42.50;
    double lat_max = 43.00;
    double lon_min = 23.00;
    double lon_max = 23.75;



    // Define the dimensions of the graph [pixels]
    double width = 750;
    double height = 500;
    double margin = 60;

    // Create the SVG file
    FILE *svg = fopen("sofia_map.svg", "w");

    if (!svg)
    {
        printf("Error creating SVG file.\n");

        fclose(file_CAMS);
        fclose(file_ERA5);
        fclose(file_CEIP);

        return 1;
    }

    // Initialize the SVG
    fprintf(svg,
    "<svg xmlns='http://www.w3.org/2000/svg' width='1100' height='750'>\n");

    fprintf(svg,
    "<rect width='100%%' height='100%%' fill='white'/>\n");

    // Find maximum CEIP emission
    double max_emission = 0.0;

    for (int i = 0; i < n_CEIP; i++)
    {
        if (emission_CEIP[i] > max_emission)
            max_emission = emission_CEIP[i];
    }

    // Plot CEIP emissions
    for (int i = 0; i < n_CEIP; i++)
    {
        double x = margin + (lon_CEIP[i] - lon_min)
                   / (lon_max - lon_min) * width;

        double y = margin + (lat_max - lat_CEIP[i])
                   / (lat_max - lat_min) * height;

        double intensity = 0.0;

        if (max_emission > 0.0)
            intensity = emission_CEIP[i] / max_emission;

        int color = 255 - (int)(255 * intensity);

        fprintf(svg,
            "<rect x='%f' y='%f' width='90' height='90' "
            "fill='rgb(255,%d,%d)' stroke='gray'/>\n",
            x - 45, y - 45, color, color);
    }

    // Plot CAMS geographical points
    for (int i = 0; i < n_CAMS; i++)
    {
        double x = margin + (lon_CAMS[i] - lon_min)
                   / (lon_max - lon_min) * width;

        double y = margin + (lat_max - lat_CAMS[i])
                   / (lat_max - lat_min) * height;

        fprintf(svg,
            "<circle cx='%f' cy='%f' r='4' fill='blue'/>\n",
            x, y);
    }

    // Plot ERA5 geographical points
    for (int i = 0; i < n_ERA5; i++)
    {
        double x = margin + (lon_ERA5[i] - lon_min)
                   / (lon_max - lon_min) * width;

        double y = margin + (lat_max - lat_ERA5[i])
                   / (lat_max - lat_min) * height;

        fprintf(svg,
            "<path d='M %f %f L %f %f M %f %f L %f %f' "
            "stroke='black' stroke-width='3'/>\n",
            x - 6, y - 6, x + 6, y + 6,
            x - 6, y + 6, x + 6, y - 6);
    }

    // Sofia city centre
    double lat_Sofia = 42.69751;
    double lon_Sofia = 23.32415;

    double x_Sofia = margin + (lon_Sofia - lon_min)
                     / (lon_max - lon_min) * width;

    double y_Sofia = margin + (lat_max - lat_Sofia)
                     / (lat_max - lat_min) * height;

    fprintf(svg,
        "<text x='%f' y='%f' fill='green' font-size='30' "
        "text-anchor='middle' dominant-baseline='central'>&#9733;</text>\n",
        x_Sofia, y_Sofia);


// Graph title
fprintf(svg,
    "<text x='435' y='25' font-size='22' "
    "text-anchor='middle' font-family='Arial'>"
    "Spatial distribution of CAMS, ERA5 and CEIP data in Sofia"
    "</text>\n");

// Longitude axis label
fprintf(svg,
    "<text x='435' y='625' font-size='16' "
    "text-anchor='middle'>Longitude [°E]</text>\n");

// Latitude axis label
fprintf(svg,
    "<text x='15' y='310' font-size='16' "
    "text-anchor='middle' transform='rotate(-90 15 310)'>"
    "Latitude [°N]</text>\n");

// Longitude coordinates
for (int i = 0; i <= 3; i++)
{
    double longitude = lon_min + i * 0.25;

    double x = margin + (longitude - lon_min)
               / (lon_max - lon_min) * width;

    fprintf(svg,
        "<text x='%f' y='590' font-size='13' "
        "text-anchor='middle'>%.2f</text>\n",
        x, longitude);
}

// Latitude coordinates
for (int i = 0; i <= 5; i++)
{
    double latitude = lat_min + i * 0.10;

    double y = margin + (lat_max - latitude)
               / (lat_max - lat_min) * height;

    fprintf(svg,
        "<text x='40' y='%f' font-size='13' "
        "text-anchor='end'>%.2f</text>\n",
        y + 4, latitude);
}

// Legend: CAMS
fprintf(svg,
    "<circle cx='100' cy='675' r='4' fill='blue'/>\n"
    "<text x='115' y='680' font-size='14'>"
    "CAMS grid points</text>\n");

// Legend: ERA5
fprintf(svg,
    "<path d='M 295 670 L 305 680 M 295 680 L 305 670' "
    "stroke='black' stroke-width='3'/>\n"
    "<text x='315' y='680' font-size='14'>"
    "ERA5 grid points</text>\n");

// Legend: CEIP
fprintf(svg,
    "<rect x='495' y='665' width='20' height='20' "
    "fill='red' stroke='gray'/>\n"
    "<text x='525' y='680' font-size='14'>"
    "CEIP emissions</text>\n");

// Legend: Sofia
fprintf(svg,
    "<text x='700' y='682' fill='green' font-size='24'>"
    "&#9733;</text>\n"
    "<text x='730' y='680' font-size='14'>"
    "Sofia city centre</text>\n");

// CEIP emission color scale
for (int i = 0; i < 100; i++)
{
    double intensity = i / 99.0;
    int color = 255 - (int)(255 * intensity);

    fprintf(svg,
        "<rect x='920' y='%f' width='25' height='5.1' "
        "fill='rgb(255,%d,%d)'/>\n",
        margin + height - (i + 1) * 5.0, color, color);
}

// Color scale values
for (int i = 0; i <= 5; i++)
{
    double value = max_emission * i / 5.0;
    double y = margin + height - i * height / 5.0;

    fprintf(svg,
        "<text x='955' y='%f' font-size='13'>"
        "%.1f</text>\n", y + 4, value);
}

// Color scale title
fprintf(svg,
    "<text x='1030' y='310' font-size='15' "
    "text-anchor='middle' transform='rotate(-90 1030 310)'>"
    "PM2.5 emissions [Mg/year]</text>\n");

// Define the geographical boundaries of the box [°]
double lat_north = 42.85;
double lat_south = 42.60;
double lon_west = 23.10;
double lon_east = 23.60;

// Calculate total emissions and emissions inside the box
double E_total = 0.0;
double E_box = 0.0;
double tolerance = 1e-5;

for (int i = 0; i < n_CEIP; i++)
{
    E_total += emission_CEIP[i];

    if (lat_CEIP[i] >= lat_south - tolerance &&
        lat_CEIP[i] <= lat_north + tolerance &&
        lon_CEIP[i] >= lon_west - tolerance &&
        lon_CEIP[i] <= lon_east + tolerance)
    {
        E_box += emission_CEIP[i];
    }
}

// Calculate the percentage of emissions captured
double percentage_emissions = 0.0;

if (E_total > 0)
{
    percentage_emissions = E_box / E_total * 100;
}

// Display results
printf("\n--- Emission coverage ---\n");
printf("Total emissions in the initial domain: %.2f\n", E_total);
printf("Total emissions inside the box: %.2f\n", E_box);
printf("Percentage of emissions captured: %.2f %%\n",
       percentage_emissions);

// Convert geographical coordinates into SVG coordinates
double x_west = margin + (lon_west - lon_min)
                / (lon_max - lon_min) * width;

double x_east = margin + (lon_east - lon_min)
                / (lon_max - lon_min) * width;

double y_north = margin + (lat_max - lat_north)
                 / (lat_max - lat_min) * height;

double y_south = margin + (lat_max - lat_south)
                 / (lat_max - lat_min) * height;

// Draw the box boundaries
fprintf(svg,
    "<rect x='%f' y='%f' width='%f' height='%f' "
    "fill='none' stroke='green' stroke-width='3' "
    "stroke-dasharray='8 5'/>\n",
    x_west, y_north, x_east - x_west, y_south - y_north);

// Add the box boundaries to the legend
fprintf(svg,
    "<rect x='100' y='710' width='25' height='15' "
    "fill='none' stroke='green' stroke-width='3' "
    "stroke-dasharray='8 5'/>\n"
    "<text x='135' y='723' font-size='14'>"
    "Selected box boundaries</text>\n");


    // Close SVG
    fprintf(svg, "</svg>\n");
    fclose(svg);

    printf("Map created successfully: sofia_map.svg\n");

    // Close CSV files
    fclose(file_CAMS);
    fclose(file_ERA5);
    fclose(file_CEIP);

   


    return 0;
}