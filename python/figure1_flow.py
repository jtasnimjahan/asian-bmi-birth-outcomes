"""
figure1_flow_v2.py

Project : Does a BMI cut-off of 23 kg/m2 identify higher-risk Asian mothers?
           Risk and classification performance for maternal and perinatal
           outcomes in a US population-based cross-sectional study, 2016-2023
Purpose : Figure 1, flow of birth records
Input   : counts from build_v2_gdm_sga_lga.sas, entered below
Output  : Figure1.tiff (600 dpi), Figure1.png, Figure1.pdf
Software: Python 3 with matplotlib
"""
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.patches import Rectangle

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
    (6.65, ["Birth records, United States, 2016–2023", "(NVSS natality files)  N = 29,950,846"]),
    (5.45, ["Singleton births", "N = 28,966,905"]),
    (4.25, ["Valid prepregnancy BMI", "N = 28,308,684"]),
    (3.05, ["Analytic sample", "N = 28,024,153 birth records"]),
]
for y, lines in main:
    box(MX, y, MW, BH, lines)
for (y0, _), (y1, _) in zip(main[:-1], main[1:]):
    arrow(cx, y0, cx, y1 + BH)

# exclusions
EX, EW = 4.55, 3.75
excl = [
    (6.05, ["Excluded: plural births", "n = 983,941"]),
    (4.85, ["Excluded: missing or implausible BMI", "(outside 13.0–69.9 kg/m²)  n = 658,221"]),
    (3.65, ["Excluded: missing maternal age, race/", "ethnicity or nativity  n = 284,531"]),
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
                        "n = 1,758,116"], bold_first=True)
box(4.6, yb, 3.6, bh2, ["Non-Asian mothers", "All other race/ethnicity groups",
                        "n = 26,266,037"], bold_first=True)
box(4.6, 0.35, 3.6, 0.75, ["Sensitivity comparator:", "non-Hispanic White mothers",
                           "n = 14,486,078"])
arrow(6.4, yb, 6.4, 1.1)

ax.text(0.4, 0.75,
        "Outcome-specific denominators exclude records with the\n"
        "outcome unknown; GDM excludes pre-existing diabetes;\n"
        "primary caesarean excludes prior caesarean.",
        fontsize=FS - 1.5, va="center", ha="left", color="#333333")

for ext, kw in (("tiff", dict(dpi=600, pil_kwargs={"compression": "tiff_lzw"})),
                ("png", dict(dpi=300)), ("pdf", {})):
    fig.savefig(f"Figure1.{ext}", facecolor="white", **kw)
