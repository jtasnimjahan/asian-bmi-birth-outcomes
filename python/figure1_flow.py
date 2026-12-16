"""
figure1_flow.py

Project : Does a BMI cut-off of 23 kg/m2 identify higher-risk Asian mothers?
           Risk and classification performance for maternal and perinatal
           outcomes in a US population-based cross-sectional study, 2016-2023
Purpose : Figure 1, flow of birth records
Input   : fig1_flow.csv written by sas/07_figure_data_table1.sas. No counts
          are typed in: every number is read from that file, and the script
          stops if the counts do not reconcile.
Output  : Figure1.tiff (600 dpi), Figure1.png, Figure1.pdf in the same folder
Usage   : python figure1_flow.py "<folder with the SAS CSV outputs>"
Software: Python 3 with matplotlib
"""
import csv
import os
import sys

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.patches import Rectangle

out_dir = sys.argv[1] if len(sys.argv) > 1 else "path/to/your/output"

with open(os.path.join(out_dir, "fig1_flow.csv"), newline="") as f:
    N = {r["item"].strip(): int(float(r["n"].replace(",", "")))
         for r in csv.DictReader(f)}

# reconciliation: each step = previous step minus its exclusion
checks = {
    "singletons = all records - plural births":
        N["singletons"] == N["all_records"] - N["excl_plural"],
    "valid BMI = singletons - BMI exclusions":
        N["valid_bmi"] == N["singletons"] - N["excl_bmi"],
    "analytic = valid BMI - other exclusions":
        N["analytic"] == N["valid_bmi"] - N["excl_other"],
    "Asian + non-Asian = analytic":
        N["asian"] + N["nonasian"] == N["analytic"],
    "White within non-Asian":
        0 < N["white"] <= N["nonasian"],
    "all exclusions positive":
        min(N["excl_plural"], N["excl_bmi"], N["excl_other"]) > 0,
}
failed = [k for k, ok in checks.items() if not ok]
if failed:
    sys.exit("Figure 1 counts do not reconcile: " + "; ".join(failed))
print("Figure 1 counts reconcile:", ", ".join(f"{k} {v:,}" for k, v in N.items()))

c = lambda k: f"{N[k]:,}"

FS = 9.5
W, H = 8.6, 7.4
fig = plt.figure(figsize=(W, H))
ax = fig.add_axes([0, 0, 1, 1]); ax.set_xlim(0, W); ax.set_ylim(0, H); ax.axis("off")


def box(x, y, w, h, lines, bold_first=False):
    ax.add_patch(Rectangle((x, y), w, h, fill=False, lw=1.1, ec="black"))
    n = len(lines); step = h / (n + 1)
    for i, t in enumerate(lines):
        ax.text(x + w / 2, y + h - step * (i + 1), t, fontsize=FS, va="center",
                ha="center", fontweight="bold" if (bold_first and i == 0) else "normal")


def ebox(x, y, w, h, lines):
    ax.add_patch(Rectangle((x, y), w, h, fill=False, lw=1.1, ec="black"))
    n = len(lines); step = h / (n + 1)
    for i, t in enumerate(lines):
        ax.text(x + 0.1, y + h - step * (i + 1), t, fontsize=FS, va="center", ha="left")


def arrow(x0, y0, x1, y1):
    ax.annotate("", xy=(x1, y1), xytext=(x0, y0),
                arrowprops=dict(arrowstyle="-|>", lw=1.1, color="black",
                                mutation_scale=10, shrinkA=0, shrinkB=0))


# main spine
MX, MW, BH = 0.5, 3.6, 0.5
cx = MX + MW / 2
main = [
    (6.65, ["Birth records, United States, 2016–2023", "(NVSS natality files)  N = " + c("all_records")]),
    (5.45, ["Singleton births", "N = " + c("singletons")]),
    (4.25, ["Valid prepregnancy BMI", "N = " + c("valid_bmi")]),
    (3.05, ["Analytic sample", "N = " + c("analytic") + " birth records"]),
]
for y, lines in main:
    box(MX, y, MW, BH, lines)
for (y0, _), (y1, _) in zip(main[:-1], main[1:]):
    arrow(cx, y0, cx, y1 + BH)

# exclusions
EX, EW = 4.55, 3.75
excl = [
    (6.05, ["Excluded: plural births", "n = " + c("excl_plural")]),
    (4.85, ["Excluded: missing or implausible BMI", "(outside 13.0–69.9 kg/m²)  n = " + c("excl_bmi")]),
    (3.65, ["Excluded: missing maternal age, race/", "ethnicity or nativity  n = " + c("excl_other")]),
]
for y, lines in excl:
    ebox(EX, y, EW, BH, lines)
    ax.annotate("", xy=(EX, y + BH / 2), xytext=(cx, y + BH / 2),
                arrowprops=dict(arrowstyle="-|>", lw=1.1, color="black",
                                mutation_scale=10, shrinkA=0, shrinkB=0))

# split into populations
yb, bh2 = 1.45, 0.95
ax.plot([cx, cx], [3.05, 2.7], color="black", lw=1.1)
ax.plot([1.9, 6.4], [2.7, 2.7], color="black", lw=1.1)
arrow(1.9, 2.7, 1.9, yb + bh2)
arrow(6.4, 2.7, 6.4, yb + bh2)
box(0.4, yb, 3.0, bh2, ["Asian mothers", "Non-Hispanic, single race",
                        "n = " + c("asian")], bold_first=True)
box(4.6, yb, 3.6, bh2, ["Non-Asian mothers", "All other race/ethnicity groups",
                        "n = " + c("nonasian")], bold_first=True)
box(4.6, 0.35, 3.6, 0.75, ["Sensitivity comparator:", "non-Hispanic White mothers",
                           "n = " + c("white")])
arrow(6.4, yb, 6.4, 1.1)

ax.text(0.4, 0.75,
        "Outcome-specific denominators exclude records with the\n"
        "outcome unknown; GDM excludes pre-existing diabetes;\n"
        "primary caesarean excludes prior caesarean.",
        fontsize=FS - 1.5, va="center", ha="left", color="#333333")

for ext, kw in (("tiff", dict(dpi=600, pil_kwargs={"compression": "tiff_lzw"})),
                ("png", dict(dpi=300)), ("pdf", {})):
    fig.savefig(os.path.join(out_dir, f"Figure1.{ext}"), facecolor="white", **kw)
