# CMT Project
## Introduction to the project
This project aims to study the influence of weather conditions on the PM2.5 concentrations and the potential effect of a reduction of the PM2.5 emissions on air quality. It focuses on the city of Sofia, Bulgaria, which experiences severe episodes of pollution during the winter.

## Project description
The program bases itself on the Eulerian box model equations, which describe the behavior of the concentrations of pollutants in the atmosphere with regards to the emission rates (primary and secondary) and other atmospherical characteristics. 

The program collects, cleans the data needed for the equations and defines the area of interest. It then calculates the secondary emission rate term, only term without data, with the other parameters of the equation. It analyzes it and replaces it in the equation with reduced primary emission rate. The program then plots graphs that show the differents scenarios of reduction and the relationships between the weather conditions and the concentrations of PM2.5.

## Installations needed to run the program
First, you will need an environment of development. The environment needs to have a C compiler, like Xcode on MacOs for example. To install Xcode, you can view this link: ... . You will need to download a version which is compatible with the processor of your computer. 

After that, the files that the repository contain can be opened in the environment of development. Open the main_sofia.m file and write the commands "mex -R2018a equadiff_mex.c equadiff.c" and "mex -R2018a simulation_mex.c simulation.c" in the terminal to compile the files written in C. The program can be run by clicking on the Run button. Several inputs are to make, depending on the month, the year and the percentage of reduction of emissions of interest.

## Credits
The work was splited like following:
- Lina Monticelli wrote the code part in MATLAB, collected, cleaned the data and plotted the graphs;
- Mélia Rochat wrote the code part in C (functions and mex files), the README file and the report, except the part on data collecting and cleaning.

We acknowledge that we made use of AI to understand particular concepts of atmospheric chemistry that we needed for the project and to proofread some parts of the code.



