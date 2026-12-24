/* The four BLAS routines liblinear needs, so nmap does not pull in a BLAS library. */
#include <math.h>
double ddot_(int*n,double*x,int*ix,double*y,int*iy){double s=0;for(int i=0;i<*n;i++)s+=x[i**ix]*y[i**iy];return s;}
int daxpy_(int*n,double*a,double*x,int*ix,double*y,int*iy){for(int i=0;i<*n;i++)y[i**iy]+=*a*x[i**ix];return 0;}
double dnrm2_(int*n,double*x,int*ix){double s=0;for(int i=0;i<*n;i++)s+=x[i**ix]*x[i**ix];return sqrt(s);}
int dscal_(int*n,double*a,double*x,int*ix){for(int i=0;i<*n;i++)x[i**ix]*=*a;return 0;}
