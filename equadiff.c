#include <stdlib.h>
#include <math.h>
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


double * equadiff(double * c, double * q, double * H, double vd, double * c0, double * u, double deltaX, double * t, int lenfile) {   

    double * R = malloc(lenfile * sizeof(double));
    double * Hs = malloc((lenfile+1) * sizeof(double));
    double * dHdt = malloc((lenfile+1) * sizeof(double));

    // Verification that the memory is allocated
    if (R == NULL|| Hs == NULL || dHdt == NULL) {
    free(Hs);
    free(dHdt);
    free(R);
    return NULL;
    }

    smooth_H(H, Hs, lenfile+1);
    derivative_H(Hs, dHdt, lenfile+1, 3600.0);
    
    
    
    double dt = 0;
    double dc = 0;
    for (int i=0; i<lenfile; i++) {
        dt = t[i+1] - t[i];
        dc = c[i+1] - c[i];

        // avoid division per zero
        if (dt == 0 || Hs[i] == 0 || deltaX == 0) {
            R[i] = NAN;
            continue;
        }

        if (dHdt[i] < 0 || dHdt[i] == 0) {
            
            double T1 = dc/dt;
            double T2 = -q[i]/Hs[i];
            double T3 = -(c0[i]*u[i])/deltaX;
            double T4 = vd*c[i]/Hs[i];
            double T5 = u[i]*c[i]/deltaX;

            R[i] = T1 + T2 + T3 + T4 + T5;

            if (R[i] > 0.01 || R[i] < -0.01) {
                mexPrintf("i=%d, R=%e\n", i, R[i]);
                mexPrintf("T1=%e, T2=%e, T3=%e\n", T1, T2, T3);
                mexPrintf("T4=%e, T5=%e\n", T4, T5);
                mexPrintf("H=%e, Hs=%e, dHdt=%e\n",
                        H[i], Hs[i], dHdt[i]);
            }

            // R[i] = dc/dt - q[i]/Hs[i] + (vd*c[i])/Hs[i] - (c0[i] - c[i])*u[i]/deltaX;
        }
        else if (dHdt[i] > 0) {
            if (i == 245) {
                mexPrintf("\n--- VERIFICATION INDICE 245 ---\n");
                mexPrintf("c[i]   = %.12e\n", c[i]);
                mexPrintf("c[i+1] = %.12e\n", c[i+1]);
                mexPrintf("q[i]   = %.12e\n", q[i]);
                mexPrintf("H[i]   = %.12e\n", H[i]);
                mexPrintf("Hs[i]  = %.12e\n", Hs[i]);
                mexPrintf("dHdt[i]= %.12e\n", dHdt[i]);
                mexPrintf("c0[i]  = %.12e\n", c0[i]);
                mexPrintf("u[i]   = %.12e\n", u[i]);
                mexPrintf("dt     = %.12e\n", dt);
                mexPrintf("vd     = %.12e\n", vd);
                mexPrintf("deltaX = %.12e\n", deltaX);
            }

            double T1 = dc/dt;
            double T2 = -q[i]/Hs[i];
            double T3 = -(c0[i]*u[i])/deltaX;
            double T4 = vd*c[i]/Hs[i];
            double T5 = u[i]*c[i]/deltaX;
            double T6 = c[i]*dHdt[i]/Hs[i];

            if (i == 245) {
                mexPrintf("T1 = %.12e\n", T1);
                mexPrintf("T2 = %.12e\n", T2);
                mexPrintf("T3 = %.12e\n", T3);
                mexPrintf("T4 = %.12e\n", T4);
                mexPrintf("T5 = %.12e\n", T5);
                mexPrintf("T6 = %.12e\n", T6);
                mexPrintf("R  = %.12e\n", R[i]);
            }

            R[i] = T1 + T2 + T3 + T4 + T5 + T6;

            if (R[i] > 0.01 || R[i] < -0.01) {
                mexPrintf("i=%d, R=%e\n", i, R[i]);
                mexPrintf("T1=%e, T2=%e, T3=%e\n", T1, T2, T3);
                mexPrintf("T4=%e, T5=%e, T6=%e\n", T4, T5, T6);
                mexPrintf("H=%e, Hs=%e, dHdt=%e\n",
                        H[i], Hs[i], dHdt[i]);
                mexPrintf("\n--- PIC DE R ---\n");
                mexPrintf("i = %d, t = %.6f jours\n", i, t[i]/86400.0);
                mexPrintf("R = %.12e\n", R[i]);

                mexPrintf("c[i]   = %.12e\n", c[i]);
                mexPrintf("c[i+1] = %.12e\n", c[i+1]);
                mexPrintf("dc/dt  = %.12e\n", dc/dt);

                mexPrintf("q      = %.12e\n", q[i]);
                mexPrintf("H      = %.12e\n", H[i]);
                mexPrintf("Hs     = %.12e\n", Hs[i]);
                mexPrintf("dHdt   = %.12e\n", dHdt[i]);

                mexPrintf("c0     = %.12e\n", c0[i]);
                mexPrintf("u      = %.12e\n", u[i]);
                mexPrintf("vd     = %.12e\n", vd);
                mexPrintf("deltaX = %.12e\n", deltaX);
                mexPrintf("dt     = %.12e\n", dt);

                mexPrintf("----------------\n");
            }

            // R[i] = dc/dt - q[i]/Hs[i] - (c0[i]*u[i])/deltaX + (vd/Hs[i] + u[i]/deltaX + dHdt[i]/Hs[i])*c[i];
        }
        else {
            R[i] = NAN;
        }

    }
    free(Hs);
    free(dHdt);
    return R;

}
