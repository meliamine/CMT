# CMT Project
## Introduction to the project
This project aims to study the influence of weather conditions on the PM2.5 concentrations and the potential effect of a reduction of the PM2.5 emissions on air quality. It focuses on the city of Sofia, Bulgaria, which experiences severe episodes of pollution during the winter.

## Project description
The program bases itself on the Eulerian box model equations, which describe the behavior of the concentrations of pollutants in the atmosphere with regards to the emission rates (primary and secondary) and other atmospherical characteristics. 

The program collects, cleans the data needed for the equations and defines the area of interest. It then calculates the secondary emission rate term, only term without data, with the other parameters of the equation. It analyzes it and replaces it in the equation with reduced primary emission rate. The program then plots graphs that show the differents scenarios of reduction and the relationships between the weather conditions and the concentrations of PM2.5.

## Installations needed to run the program
Prerequisite tools:
- Compiler C (can be found in an environment of development, like Xcode on MacOs for example).

Open the main_sofia.m file and write the commands 
```
mex -R2018a equadiff_mex.c equadiff.c
``` 
```
mex -R2018a simulation_mex.c simulation.c
```
```
mex -R2018a equadiffv2_mex.c equadiffv2.c
```
and
```
mex -R2018a simulationv2_mex.c simulationv2.c
```
in the terminal to compile the files written in C. 

Several inputs are to make, depending on the month, the year and the percentage of reduction of emissions of interest:

<img src="Images/MonthOfInterest.png" width="200" alt="Month of interest">

<img src="Images/YearOfInterest.png" width="150" alt="Year of interest">

<img src="Images/ReductionOfInterest.png" width="400" alt="Reduction percentage of interest">

## Credits
The work was splited like following:
- Lina Monticelli wrote the code part in MATLAB, collected, cleaned the data and plotted the graphs;
- Mélia Rochat wrote the code part in C (functions and mex files), the README file and the report, except the Practical approach part.

We acknowledge that we made use of AI to understand particular concepts of atmospheric chemistry that we needed for the project and to proofread some parts of the code.



