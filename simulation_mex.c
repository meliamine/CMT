#include "mex.h"
#include <limits.h>
#include <math.h>
#include <stdlib.h>

// call of the function we refer to
double * simulation(double ci0, double * R, double * q, double * H, double vd, double * c0, double * u, double deltaX, double * t, int lenfile);

void mexFunction(int nlhs, mxArray *plhs[], int nrhs, const mxArray *prhs[]) {

    // this function's goal is to make the correspondence between the parameters in C and the parameters in MATLAB
    // Verify that we have the right sizes of inputs and outputs of the function simulation
    if (nrhs != 9 || nlhs != 1) {
        mexErrMsgIdAndTxt("equadiff:arguments",
                         "9 entrees et 1 sortie requises.");
    }
    
    int lenfile = (int)(mxGetNumberOfElements(prhs[8])-1);

    // Verify types and sizes of variables 
    for (int i = 0; i < nrhs; i++) {

        if (!mxIsDouble(prhs[i]) ||
            mxIsComplex(prhs[i]) ||
            mxIsSparse(prhs[i])) {

            mexErrMsgIdAndTxt("equadiff:type",
                             "Donnees double reelles requises.");
        }

        mwSize n = mxGetNumberOfElements(prhs[i]);

        if (i == 0 || i == 4 || i == 7) {

            if (n != 1) {
                mexErrMsgIdAndTxt("equadiff:scalar",
                                 "Un scalaire est attendu.");
            }

        }
        else {

            mwSize taille_min;

            if (i == 3 || i == 8) {
                taille_min = lenfile + 1;
            }
            else {
                taille_min = lenfile;
            }

            if (n < taille_min ||
                mxGetNumberOfDimensions(prhs[i]) != 2 ||
                (mxGetM(prhs[i]) != 1 &&
                 mxGetN(prhs[i]) != 1)) {

                mexErrMsgIdAndTxt("equadiff:size",
                                 "Vecteur de taille invalide.");
            }
        }
    }

    // Values of variables are taken from MATLAB to be put in our function
    double ci0 = mxGetScalar(prhs[0]);
    double * R = mxGetDoubles(prhs[1]);
    double * q = mxGetDoubles(prhs[2]);
    double * H = mxGetDoubles(prhs[3]);
    double vd = mxGetScalar(prhs[4]);
    double * c0 = mxGetDoubles(prhs[5]);
    double * u = mxGetDoubles(prhs[6]);
    double deltaX = mxGetScalar(prhs[7]);
    double * t = mxGetDoubles(prhs[8]);

    // Outputs in MATLAB
    plhs[0] = mxCreateDoubleMatrix(lenfile+1, 1, mxREAL);

    double *c_matlab = mxGetDoubles(plhs[0]);

    // Call of the function
    double * c = simulation(ci0, R, q, H, vd, c0, u, deltaX, t, lenfile);

    // Verify the output
    if (c == NULL) {
        mexErrMsgIdAndTxt("equadiff:memory",
                         "Erreur d'allocation de memoire.");
    }

    // Copy of the results in MATLAB
    for (int i = 0; i < lenfile+1; i++) {
        c_matlab[i] = c[i];
    }

    // Free the memory allocated for c 
    free(c);

}