#include <stdlib.h>

double simulation(double * R, double * q, double * H, double vd, double * c0, double * u, double deltaX, double * t, int lenfile) {
    // Resolution of the differential equation
    int h = 3600; // unit:s, time step we take first
    double * k1 = malloc(lenfile * sizeof(double));
    double * k2 = malloc(lenfile * sizeof(double));
    double * k3 = malloc(lenfile * sizeof(double));
    double * k4 = malloc(lenfile * sizeof(double));
    double * c = malloc(lenfile * sizeof(double)); // il faut encore initialiser c sinon ça marche pas
    double dH = 0;
    double dt = 0;
    double dc = 0;
    for (int i=0; i<lenfile; i++) {
        dH = H[i+1] - H[i];
        dt = t[i+1] - t[i];
        dc = c[i+1] - c[i];

        if (dH/dt < 0 || dH/dt == 0) {
            k1[i] = q[i]/H[i] + R[i] - (vd*c[i])/H[i] + (c0[i]-c[i])*u[i]/deltaX;
            k2[i] = q[i]/H[i] + R[i] - (vd*(c[i] + h*k1[i]/2))/H[i] + (c0[i]-(c[i] + h*k1[i]/2))*u[i]/deltaX;
            k3[i] = q[i]/H[i] + R[i] - (vd*(c[i] + h*k2[i]/2))/H[i] + (c0[i]-(c[i] + h*k2[i]/2))*u[i]/deltaX;
            k4[i] = q[i]/H[i] + R[i] - (vd*(c[i] + h*k3[i]))/H[i] + (c0[i]-(c[i] + h*k3[i]))*u[i]/deltaX;
            c[i+1] = c[i] + h/6*(k1[i]+2*k2[i]+2*k3[i]+k4[i]);
        }
        else if (dH/dt > 0) {
            k1[i] = q[i]/H[i] + R[i] - (vd*c[i])/H[i] + (c0[i]-c[i])*u[i]/deltaX - (c[i]*dH)/(H[i]*dt);
            k2[i] = q[i]/H[i] + R[i] - (vd*(c[i] + h*k1[i]/2))/H[i] + (c0[i]-(c[i] + h*k1[i]/2))*u[i]/deltaX - ((c[i] + h*k1[i]/2)*dH)/(H[i]*dt);
            k3[i] = q[i]/H[i] + R[i] - (vd*(c[i] + h*k2[i]/2))/H[i] + (c0[i]-(c[i] + h*k2[i]/2))*u[i]/deltaX - ((c[i] + h*k2[i]/2)*dH)/(H[i]*dt);
            k4[i] = q[i]/H[i] + R[i] - (vd*(c[i] + h*k3[i]))/H[i] + (c0[i]-(c[i] + h*k3[i]))*u[i]/deltaX - ((c[i] + h*k3[i])*dH)/(H[i]*dt);
            c[i+1] = c[i] + h/6*(k1[i]+2*k2[i]+2*k3[i]+k4[i]);
        }
    }
    // il faudrait plot l'equa diff avec differents h pour pouvoir quel pas de temps est le plus adapté
    // return c;
}