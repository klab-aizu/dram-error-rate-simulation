## DRAM Error Rate vs Supply Voltage Simulation
This repository contains codes to simulate error rate for DRAM cell with HSPICE

### 1. Log into zxp007 (or environment where HSPICE is available)
```
ssh username@zxp007
```

### 2. Activate cad tools
```
source /home/share/cad_sh/vsim.sh
```

### 3. Clone this repository
```
git clone 
```

### 4. Run a simulation for single cell
```
hspice -i dram_single_sim.sp -o dram.lis
```
dram.sh simulates:
- Set up the 1T1C DRAM cell (access transistor + storage capacitor)
- Define transistor parameters, capacitance, and supply voltage (With random variances)
- Set the initial storage-node voltage
- Disable the wordline
- Monitor storage-node voltage over time
- Account for leakage and other modeled variations

Example result for 0.95 V norminal voltage:
![image](img/DRAM Storage Capacitor Voltage vs. Simulation Time (VDD nominal = 0.95 V).png)

### 5. Run a MonteCarlo simulation (0.801-1.30 V norminal voltage, step 10mv, 1000 trieal each)
Run simulation:  
```
chmod +x run_vdd_sweep.sh
./run_vdd_sweep.sh
```

Plot result:
```
python3 plot_error_ratio.py
```
Result plot is saved under mc_vdd_results_0801_to_1300/
![image](img/error_ratio_vs_vdd.png)
