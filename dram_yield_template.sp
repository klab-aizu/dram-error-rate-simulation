* DRAM 1T1C retention-yield Monte Carlo template
* VDD_NOM is replaced by run_vdd_sweep.sh for each sweep point.

* Randomized parameters
.param VDD_NOM  = 0.810
.param VDD_SIG  = 0.1
.param VDD_DIST = 2.1
.param L_VAL    = 45e-9
.param W_VAL    = 120e-9
.param CAP_MEAN = 27.5f
.param CAP_SIG  = 0.2
.param CAP_DIST = 2.1

.param VDD_GAUSS = GAUSS(VDD_NOM, VDD_SIG, VDD_DIST)
.param VDD_VAL   = VDD_GAUSS
.param CAP_VAL   = GAUSS(CAP_MEAN, CAP_SIG, CAP_DIST)

.include "45nm_HP.pm"

* Circuit definition
VSUP X 0 'VDD_VAL/2'
VG   Y 0 0
M1 X Y Z 0 nmos L=L_VAL W=W_VAL
C1 Z 0 CAP_VAL
.IC V(Z)=VDD_VAL

* For the 7.8-us pass/fail test, simulate only slightly beyond the limit.
* 0.001u = 1 ns output step; 8u end time includes the 7.8u measurement.
.TRAN 0.001u 8u SWEEP MONTE=1000

* Simulation options
.OPTION POST BRIEF NOMOD PROBE MEASOUT MEASFAIL=1
.OPTION RANDOM_GENERATOR=mcg

* Measure initial voltage and storage voltage at the retention limit.
.MEASURE TRAN V_INIT     FIND V(Z) AT=0
.MEASURE TRAN V_AT_LIMIT FIND V(Z) AT=7.8u

* 1 = pass (storage node remains above 0.8 V at 7.8 us), 0 = fail.
.MEASURE TRAN RET_PASS PARAM='(V_AT_LIMIT >= 0.8)'

.END
