# CMT Project
## Introduction to the project
This project aims to study the influence of weather conditions on the PM2.5 concentrations and how a reduction of the PM2.5 emissions could improve air quality. It focuses on the city of Sofia, Bulgaria, which experiences severe episodes of pollution during the winter.

## Project description
The program bases itself on the Eulerian box model equations, which describes the behavior of the concentrations of pollutants in the atmosphere with regards to the emission rate (primary and secondary) and other atmospherical characteristics. 

The program collects, cleans the data needed for the equations and defines the area of interest. It then calculates the secondary emission rate term, only term without data, with the other parameters of the equation. It analyzes it and replaces it in the equation with reduced primary emission rate. The program then plots graphs that show the differents scenarios of reduction and the relationships between the weather conditions and the concentrations of PM2.5.

## Installations needed to run the program
First, you will need an environment of development to read and run the code (both parts C and MATLAB). The environment needs to have a C compiler, like Xcode on MacOs for example. 


