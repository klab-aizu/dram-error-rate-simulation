#!/usr/bin/env bash
set -euo pipefail

# Coarse sweep: 0.801, 0.811, ..., 1.291, 1.300 V.
# This gives 51 nominal supply-voltage points.
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

TEMPLATE="${1:-dram_yield_template.sp}"
RESULTS_DIR="${2:-mc_vdd_results_0801_to_1300}"
HSPICE_BIN="${HSPICE_BIN:-hspice}"

if [[ ! -f "$TEMPLATE" ]]; then
  echo "ERROR: Netlist template not found: $SCRIPT_DIR/$TEMPLATE" >&2
  exit 1
fi

if [[ ! -f "45nm_HP.pm" ]]; then
  echo "ERROR: 45nm_HP.pm must be in $SCRIPT_DIR." >&2
  exit 1
fi

if ! command -v "$HSPICE_BIN" >/dev/null 2>&1; then
  echo "ERROR: Cannot find HSPICE executable '$HSPICE_BIN'." >&2
  echo "Set HSPICE_BIN to its executable path if necessary." >&2
  exit 1
fi

mkdir -p "$RESULTS_DIR"
cp -f "45nm_HP.pm" "$RESULTS_DIR/45nm_HP.pm"

# 801..1291 mV in 10 mV increments, followed by the exact 1300 mV endpoint.
# 50 points from seq + 1 final endpoint = 51 points total.
for mv in $(seq 801 10 1291) 1300; do
  vdd="$(awk -v n="$mv" 'BEGIN { printf "%.3f", n/1000 }')"
  tag="${vdd/./p}"
  netlist="$RESULTS_DIR/dram_${tag}.sp"
  outbase="$RESULTS_DIR/vdd_${tag}"

  sed -E \
    "s/^([[:space:]]*\\.param[[:space:]]+VDD_NOM[[:space:]]*=[[:space:]]*)[^[:space:]]+/\\1${vdd}/I" \
    "$TEMPLATE" > "$netlist"

  if ! grep -Eiq "^[[:space:]]*\\.param[[:space:]]+VDD_NOM[[:space:]]*=[[:space:]]*${vdd}([[:space:]]|$)" "$netlist"; then
    echo "ERROR: Failed to set VDD_NOM=$vdd in $netlist" >&2
    exit 1
  fi

  # Clear prior output files for this exact voltage only.
  rm -f "${outbase}".*

  echo "[HSPICE] VDD_NOM=$vdd V, Monte Carlo=1000"
  "$HSPICE_BIN" -i "$netlist" -o "$outbase" > "${outbase}.console.log" 2>&1

  if [[ ! -s "${outbase}.mt0" ]]; then
    echo "ERROR: Missing ${outbase}.mt0" >&2
    echo "Check ${outbase}.lis and ${outbase}.console.log." >&2
    exit 1
  fi
done

echo "Sweep complete: 51 supply points x 1000 Monte Carlo trials."
echo "Results: $SCRIPT_DIR/$RESULTS_DIR"
echo "Plot with: python3 plot_error_ratio.py $RESULTS_DIR"