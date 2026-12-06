#include <stdlib.h>
#include "mex.h"

// smoothing of H with the Savitzky-Golay method of order 2 with 11 points
void smooth_H(double * H, double * Hs, int n) {

    double coeff[11] = {
        -36.0/429.0, 9.0/429.0, 44.0/429.0,
        69.0/429.0, 84.0/429.0, 89.0/429.0,
        84.0/429.0, 69.0/429.0, 44.0/429.0,
        9.0/429.0, -36.0/429.0};

    for (int i=0; i<n; i++) {
        Hs[i] = 0.0;

        for (int j= -5; j<=5; j++) {
            int k = i + j;

            // avoid edge problems
            if (k < 0) k = 0;
            if (k >= n) k = n - 1;

            Hs[i] += coeff[j + 5] * H[k];
        }
    }
}

// smoothed, centred derivative 
void derivative_H(double * H, double * dHdt, int n, double dt) {

    // edge at the beginning
    dHdt[0] = (H[1] - H[0]) / dt;

    for (int i = 1; i < n - 1; i++) {
        dHdt[i] = (H[i+1] - H[i-1]) / (2.0 * dt);
    }

    // edge at the end
    dHdt[n-1] = (H[n-1] - H[n-2]) / dt;
}


double * simulation(double ci0, double * R, double * q, double * H, double vd, double * c0, double * u, double deltaX, double * t, int lenfile) {
    // Resolution of the differential equation
    double k1;
    double k2;
    double k3;
    double k4;
    double * c = malloc((lenfile+1) * sizeof(double)); 
    double * Hs = malloc((lenfile+1) * sizeof(double));
    double * dHdt = malloc((lenfile+1) * sizeof(double));

    // Verification that the memory is allocated
    if (c == NULL|| Hs == NULL || dHdt == NULL) {
    free(Hs);
    free(dHdt);
    free(c);
    return NULL;
    }

    smooth_H(H, Hs, lenfile+1);
    derivative_H(Hs, dHdt, lenfile+1, 3600.0);

    c[0] = ci0;
    
    double dt = 0;
    for (int i=0; i<lenfile; i++) {
        dt = t[i+1] - t[i]; // time step we take (3600 s)

        // avoid division per zero
        if (Hs[i] == 0 || deltaX == 0) {
            c[i] = NAN;
            continue;
        }
        

        if (dHdt[i] < 0 || dHdt[i] == 0) {
            k1 = q[i]/Hs[i] + R[i] - (vd*c[i])/Hs[i] + (c0[i]-c[i])*u[i]/deltaX;
            k2 = q[i]/Hs[i] + R[i] - (vd*(c[i] + dt*k1/2))/Hs[i] + (c0[i]-(c[i] + dt*k1/2))*u[i]/deltaX;
            k3 = q[i]/Hs[i] + R[i] - (vd*(c[i] + dt*k2/2))/Hs[i] + (c0[i]-(c[i] + dt*k2/2))*u[i]/deltaX;
            k4 = q[i]/Hs[i] + R[i] - (vd*(c[i] + dt*k3))/Hs[i] + (c0[i]-(c[i] + dt*k3))*u[i]/deltaX;
            c[i+1] = c[i] + dt/6.0*(k1+2*k2+2*k3+k4);
        }
        else if (dHdt[i] > 0) {
            k1 = q[i]/Hs[i] + R[i] - (vd*c[i])/Hs[i] + (c0[i]-c[i])*u[i]/deltaX - (c[i]*dHdt[i])/Hs[i];
            k2 = q[i]/Hs[i] + R[i] - (vd*(c[i] + dt*k1/2))/Hs[i] + (c0[i]-(c[i] + dt*k1/2))*u[i]/deltaX - ((c[i] + dt*k1/2)*dHdt[i])/Hs[i];
            k3 = q[i]/Hs[i] + R[i] - (vd*(c[i] + dt*k2/2))/Hs[i] + (c0[i]-(c[i] + dt*k2/2))*u[i]/deltaX - ((c[i] + dt*k2/2)*dHdt[i])/Hs[i];
            k4 = q[i]/Hs[i] + R[i] - (vd*(c[i] + dt*k3))/Hs[i] + (c0[i]-(c[i] + dt*k3))*u[i]/deltaX - ((c[i] + dt*k3)*dHdt[i])/Hs[i];
            c[i+1] = c[i] + dt/6*(k1+2*k2+2*k3+k4);
        }
        if (c[i+1] < 0) {
            c[i+1] = 0;
        }
    }
    free(c);
    free(Hs);
    free(dHdt);
    return c;
}