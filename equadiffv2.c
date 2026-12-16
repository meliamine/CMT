#include <stdlib.h>
#include <math.h>
#include "mex.h"


double * equadiff(double * c, double * q, double * H, double * vd, double * c0, double * u, double deltaX, double * t, int lenfile) {   
    
    // equadiff calculates the secondary production rate of PM2.5 R
    
    // Parameters:
    // c: concentrations inside the box
    // q: emission rate
    // H: mixing layer height
    // vd: dry deposition velocity
    // c0: incoming background concentrations
    // u: windspeed
    // deltaX: box length, width of Sofia
    // t: time
    // lenfile: length of the file of each parameters (each have the same)

    // returns the secondary production rate of PM2.5, R

    double * R = malloc(lenfile * sizeof(double));

    // Verification that the memory is allocated
    if (R == NULL) {
    free(R);
    return NULL;
    }
    
    double dH = 0;
    double dt = 0;
    double dc = 0;
    for (int i=0; i<lenfile; i++) {
        // derivatives
        dH = H[i+1] - H[i];
        dt = t[i+1] - t[i];
        dc = c[i+1] - c[i];

        // avoid division per zero
        if (dt == 0 || H[i] == 0 || deltaX == 0) {
            R[i] = NAN;
            continue;
        }

        if (dH/dt < 0 || dH/dt == 0) {

            R[i] = dc/dt - q[i]/H[i] + (vd[i]*c[i])/H[i] - (c0[i] - c[i])*u[i]/deltaX;
        }
        else if (dH/dt > 0) {

            R[i] = dc/dt - q[i]/H[i] - (c0[i]*u[i])/deltaX + (vd[i]/H[i] + u[i]/deltaX + dH/(H[i]*dt))*c[i];
        }
        else {
            R[i] = NAN;
        }

    }
    return R;

}
