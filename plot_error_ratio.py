#!/usr/bin/env python3
"""Plot DRAM retention failure ratio from HSPICE .mt0 measurement files.
Python 3.6+ compatible.
"""

import csv
import math
import re
import sys
from pathlib import Path

import matplotlib.pyplot as plt

EXPECTED_TRIALS = 1000
RETENTION_LIMIT_US = 7.8
STORAGE_THRESHOLD_V = 0.8


def split_fields(line):
    line = line.strip()
    if not line:
        return []
    if "," in line:
        return [x.strip().strip('"') for x in next(csv.reader([line]))]
    return line.split()


def parse_pass(token):
    token = token.strip().strip(",;").lower()
    if token in ("failed", "fail", "false", "no"):
        return False
    if token in ("true", "yes"):
        return True
    try:
        value = float(token)
    except ValueError:
        return None
    if not math.isfinite(value):
        return False
    return value >= 0.5


def read_ret_pass(path):
    lines = path.read_text(errors="replace").splitlines()
    data = []
    for i, line in enumerate(lines):
        header = [x.lower().strip() for x in split_fields(line)]
        if "ret_pass" not in header:
            continue
        col = header.index("ret_pass")
        for row in lines[i + 1:]:
            fields = split_fields(row)
            if not fields:
                continue
            if "ret_pass" in [x.lower() for x in fields]:
                break
            if col < len(fields):
                value = parse_pass(fields[col])
                if value is not None:
                    data.append(value)
    return data


def voltage_from_file(path):
    m = re.search(r"vdd_(\d+)p(\d+)\.mt0$", path.name, re.I)
    if not m:
        raise ValueError("Unexpected .mt0 filename: {}".format(path.name))
    return float(m.group(1) + "." + m.group(2))


def main():
    folder = Path(sys.argv[1]) if len(sys.argv) > 1 else Path("mc_vdd_results_0801_to_1300")
    if not folder.is_dir():
        print("ERROR: Results folder does not exist: {}".format(folder), file=sys.stderr)
        return 2

    # Important: read .mt0 only. Do not ingest .hmt0.csv/.qqt0.csv/.tail0.csv.
    files = sorted(folder.glob("vdd_*.mt0"), key=voltage_from_file)
    if not files:
        print("ERROR: No vdd_*.mt0 files found.", file=sys.stderr)
        return 2

    summary = []
    for path in files:
        values = read_ret_pass(path)
        if len(values) != EXPECTED_TRIALS:
            print(
                "ERROR: {} contains {} RET_PASS samples; expected {}.".format(
                    path.name, len(values), EXPECTED_TRIALS
                ),
                file=sys.stderr,
            )
            return 2

        total = len(values)
        failures = total - sum(values)
        ratio = 100.0 * failures / total
        vdd = voltage_from_file(path)
        summary.append((vdd, total, failures, ratio))
        print("VDD_NOM={:.3f} V: {}/{} failures ({:.3f}%)".format(
            vdd, failures, total, ratio
        ))

    csv_path = folder / "error_ratio_summary.csv"
    with csv_path.open("w", newline="") as f:
        writer = csv.writer(f)
        writer.writerow(["VDD_NOM_V", "N_TRIALS", "N_FAILURES", "ERROR_RATIO_PERCENT"])
        for row in summary:
            writer.writerow(["{:.3f}".format(row[0]), row[1], row[2], "{:.6f}".format(row[3])])

    xs = [row[0] for row in summary]
    ys = [row[3] for row in summary]

    fig, ax = plt.subplots(figsize=(9.5, 5.8))
    ax.plot(xs, ys, marker="o", linewidth=1.6, markersize=4)
    ax.set_xlabel("Nominal supply voltage, VDD_NOM (V)")
    ax.set_ylabel("Retention failure ratio (%)")
    ax.set_title("DRAM Monte Carlo Retention Failure Ratio vs. Supply Voltage", pad=28)
    ax.text(
        0.5, 1.015,
        "Failure criterion: V_SN({:.1f} µs) < {:.1f} V".format(
            RETENTION_LIMIT_US, STORAGE_THRESHOLD_V
        ),
        transform=ax.transAxes, ha="center", va="bottom", fontsize=9
    )
    ax.set_xlim(min(xs) - 0.01, max(xs) + 0.01)
    ax.set_ylim(0, 100)
    ax.grid(True, alpha=0.3)
    fig.tight_layout()

    png_path = folder / "error_ratio_vs_vdd.png"
    fig.savefig(str(png_path), dpi=200, bbox_inches="tight")
    print("\nSaved summary: {}".format(csv_path))
    print("Saved plot:    {}".format(png_path))
    plt.show()
    return 0


if __name__ == "__main__":
    sys.exit(main())