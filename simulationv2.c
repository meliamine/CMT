#include <stdlib.h>
#include "mex.h"
#include <math.h>


double * simulation(double ci0, double * R, double * q, double * H, double * vd, double * c0, double * u, double deltaX, double * t, int lenfile) {
    // simulation calculates the concentrations of PM2.5

    // Parameters:
    // ci0: first concentration of the month, inside the box
    // R: secondary production rate
    // q: emission rate
    // H: mixing layer height
    // vd: dry deposition velocity
    // c0: incoming background concentrations
    // u: windspeed
    // deltaX: box length, width of Sofia
    // t: time
    // lenfile: length of the file of each parameters (each have the same)

    // Returns: c, the concentrations of PM2.5

    
    // Resolution of the differential equation
    double k1;
    double k2;
    double k3;
    double k4;
    double * c = malloc((lenfile+1) * sizeof(double)); 

    // Verification that the memory is allocated
    if (c == NULL) {
    free(c);
    return NULL;
    }

    c[0] = ci0;
    double dH = 0;
    double dt = 0;
    for (int i=0; i<lenfile; i++) {
        dH = H[i+1] - H[i];
        dt = t[i+1] - t[i]; // time step we take (3600 s)

        // avoid division per zero
        if (H[i] == 0 || deltaX == 0) {
            c[i+1] = NAN;
            continue;
        }
        

        if (dH/dt < 0 || dH/dt == 0) {
            k1 = q[i]/H[i] + R[i] - (vd[i]*c[i])/H[i] + (c0[i]-c[i])*u[i]/deltaX;
            k2 = q[i]/H[i] + R[i] - (vd[i]*(c[i] + dt*k1/2))/H[i] + (c0[i]-(c[i] + dt*k1/2))*u[i]/deltaX;
            k3 = q[i]/H[i] + R[i] - (vd[i]*(c[i] + dt*k2/2))/H[i] + (c0[i]-(c[i] + dt*k2/2))*u[i]/deltaX;
            k4 = q[i]/H[i] + R[i] - (vd[i]*(c[i] + dt*k3))/H[i] + (c0[i]-(c[i] + dt*k3))*u[i]/deltaX;
            c[i+1] = c[i] + dt/6.0*(k1+2*k2+2*k3+k4);
        }
        else if (dH/dt > 0) {
            k1 = q[i]/H[i] + R[i] - (vd[i]*c[i])/H[i] + (c0[i]-c[i])*u[i]/deltaX - (c[i]*dH)/(H[i]*dt);
            k2 = q[i]/H[i] + R[i] - (vd[i]*(c[i] + dt*k1/2))/H[i] + (c0[i]-(c[i] + dt*k1/2))*u[i]/deltaX - ((c[i] + dt*k1/2)*dH)/(H[i]*dt);
            k3 = q[i]/H[i] + R[i] - (vd[i]*(c[i] + dt*k2/2))/H[i] + (c0[i]-(c[i] + dt*k2/2))*u[i]/deltaX - ((c[i] + dt*k2/2)*dH)/(H[i]*dt);
            k4 = q[i]/H[i] + R[i] - (vd[i]*(c[i] + dt*k3))/H[i] + (c0[i]-(c[i] + dt*k3))*u[i]/deltaX - ((c[i] + dt*k3)*dH)/(H[i]*dt);
            c[i+1] = c[i] + dt/6*(k1+2*k2+2*k3+k4);
        }
        if (c[i+1] < 0) {
            c[i+1] = 0;
        }
    }
    
    return c;
}