* DRAM 1T1C single-cell retention time simulation

* Parameters
.param VDD_NOM  = 0.810
.param L_VAL    = 45e-9
.param W_VAL    = 120e-9
.param CAP_VAL  = 27.5f

.include "45nm_HP.pm"

* Circuit definition
VSUP X 0 'VDD_NOM/2'
VG   Y 0 0
M1 X Y Z 0 nmos L=L_VAL W=W_VAL
C1 Z 0 CAP_VAL
.IC V(Z)=VDD_NOM

* Transient simulation
.TRAN 0.001u 100u

* Simulation options
.OPTION POST BRIEF NOMOD PROBE MEASOUT

* Measure initial and storage-node voltage
.MEASURE TRAN V_INIT FIND V(Z) AT=0

* Measure time when storage voltage reaches 0.8 V
.MEASURE TRAN RTL WHEN V(Z)=0.8 FALL=1

.END