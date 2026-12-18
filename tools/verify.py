"""Check release CSVs and optionally compare with PDF tables using pdftotext."""
import csv
from collections import Counter
from itertools import combinations
from math import isclose
from pathlib import Path
import re
from statistics import mean, median
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
METRICS = "NMI ARI F1 Purity ACC Kappa Precision Recall Avg6".split()
IDS = [f"M{i}" for i in range(1, 77)]
DS = [f"D{i}" for i in range(1, 87)]


def read(name):
    with (ROOT / "data" / f"{name}.csv").open(encoding="utf-8-sig", newline="") as f:
        return list(csv.DictReader(f))


def keyed(name, *keys):
    rows = read(name)
    result = {tuple(x[k] for k in keys) if len(keys) > 1 else x[keys[0]]: x for x in rows}
    assert len(result) == len(rows), name
    return result


def check(x, y):
    assert isclose(float(x), float(y), abs_tol=1e-9), (x, y)


common = keyed("methods40", "ID")
full = keyed("methods86", "ID")
variants = keyed("variants", "ID")
scores = keyed("scores", "ID", "DatasetID")
times = keyed("runtime", "ID", "DatasetID")
sd = keyed("std", "ID", "DatasetID")
variability = keyed("variant_sd", "ID")
assert common.keys() == full.keys() == variants.keys() == set(IDS)
assert len(scores) == 6536 and len(times) == 3040 and len(sd) == 1760
assert len(variability) == 44
assert sum(int(x["Count"]) for x in full.values()) == 6256
assert sum(x["Count"] == "86" for x in full.values()) == 54
assert Counter(x["decision"] for x in read("audit")) == dict(keep=581, merge=22, exclude=2, add=2)
assert keyed("datasets", "ID")["D28"] == dict(ID="D28", Name="Glass", Samples="214", Features="9", Classes="6")
for rank, i in enumerate(sorted(IDS, key=lambda i: -float(common[i]["Avg6"])), 1):
    assert int(common[i]["Rank40"]) == rank
    observed = []
    for j in DS:
        x = scores[i, j]
        if not x["NMI"]:
            assert j not in DS[:40] and all(x[k] == "" for k in METRICS)
            continue
        check(mean(float(x[k]) for k in METRICS[:6]), x["Avg6"])
        observed.append(x)
    assert len(observed) == int(full[i]["Count"])
    for k in METRICS:
        check(mean(float(x[k]) for x in observed[:40]), common[i][k])
        check(mean(float(x[k]) for x in observed), full[i][k])
        if i in variability:
            check(mean(float(sd[i, j][k]) for j in DS[:40]), variability[i][k])
    seconds = [float(times[i, j]["Seconds"]) for j in DS[:40]]
    check(mean(seconds), common[i]["MeanSec"])
    check(median(seconds), common[i]["MedSec"])

groups = keyed("averages", "Category")
noise = keyed("variant_base_noise_metrics", "ID", "Setting")
for c, x in groups.items():
    ids = [i for i in IDS if c == "Overall" or full[i]["Category"] == c]
    assert len(ids) == int(x["Variants"])
    check(mean(float(common[i]["MeanSec"]) for i in ids), x["Mean"])
    for k in METRICS:
        check(mean(float(common[i][k]) for i in ids), x[k])
    for row in read("category_metrics"):
        if row["Category"] == c:
            for k in METRICS:
                check(mean(float(noise[i, row["Setting"].upper()][k]) for i in ids), row[k])

tests = keyed("wilcoxon", "Metric", "A", "B")
pairs = list(combinations([c for c in groups if c != "Overall"], 2))
for k in METRICS:
    rows = sorted([tests[k, a, b] for a, b in pairs], key=lambda x: float(x["p"]))
    adjusted = 0
    for n, row in enumerate(rows):
        assert sum(int(row[c]) for c in "WLT") == 40
        adjusted = max(adjusted, min(1, (21-n)*float(row["p"])))
        check(row["Holm"], adjusted)

inputs = keyed("input_by_dataset", "ID", "DatasetID", "Mode")
assert len(inputs) == 480
for x in read("input_comparison"):
    ids = IDS[64:70] if x["ID"] == "Mean" else [x["ID"]]
    for k in METRICS + ["SD"]:
        ind, feat = (mean(float(inputs[i, j, mode][k]) for i in ids for j in DS[:40])
                     for mode in ["Ind", "Feat"])
        check(x[k], {"Ind": ind, "Feat": feat, "Delta": feat-ind}[x["Mode"]])
assert len(read("calibration")) == 28
assert read("scalability")[-1]["M73 ResCE (s)"] == "4215.156"
print("Verified coverage, scores, timings, variability, noise, Holm corrections and input comparisons.")

if "--pdf" in sys.argv:
    for name, page in [("A Comprehensive Survey of Ensemble Clustering", 22), ("Supplementary Material", 23)]:
        text = subprocess.check_output(["pdftotext", "-layout", "-f", str(page), "-l", str(page),
                                        str(ROOT / (name + ".pdf")), "-"]).decode("utf8")
        for i in IDS:
            line, = [line for line in text.splitlines() if i + " (" in line]
            cols = line.split(variants[i]["Year"])[-1].split()
            if page == 22:
                expected = [f"{float(common[i][k]):.4f}" for k in METRICS]
                expected.extend([f"{float(common[i]['MeanSec']):.3f}", common[i]["Rank40"]])
            else:
                count = full[i]["Count"]
                assert re.fullmatch(r"\([\d.]+%\)", cols[1])
                assert abs(float(cols[1][1:-2]) - int(count)*100/86) < 0.051
                expected = [count, cols[1]] + [f"{float(full[i][k]):.4f}" for k in METRICS[:-1]]
            assert cols == expected, (i, cols, expected)
    print("Verified all 76 rows in both Table 5 and Table S5.")
