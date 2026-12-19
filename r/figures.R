## figures.R
##
## Project : Does a BMI cut-off of 23 kg/m2 identify higher-risk Asian mothers?
##           Risk and classification performance for maternal and perinatal
##           outcomes in a US population-based cross-sectional study, 2016-2023
## Purpose : Figure 1  flow of birth records (counts checked for reconciliation)
##           Figure 2  risk across BMI, Asian vs non-Asian, with the
##                     risk-matched BMI marked
##           Figure 3  sensitivity vs share of records flagged at BMI >=23
##                     and >=25, by population
##           eFigure   Asian subgroups: share flagged and sensitivity
## Input   : CSV files written by the SAS scripts (no values are typed in):
##             fig1_flow.csv, fig2_curves.csv,
##             fig2_observed.csv                   07_figure_data_table1.sas
##             risk_matched_bmi.csv                03_risk_matched_bmi.sas
##             classification.csv                  04_classification_auc.sas
##             asian_subgroups.csv                 05_adjusted_and_subgroups.sas
## Output  : .tiff (600 dpi) and .png
## Software: R 4.x, ggplot2

library(ggplot2)

## Folder that holds the CSV outputs of the SAS scripts (&outdir)
out_dir <- "path/to/your/output"

## Set to TRUE to add White mothers to Figure 2 (sensitivity version)
show_white <- FALSE

save_fig <- function(p, name, w, h) {
  ggsave(file.path(out_dir, paste0(name, ".tiff")), p, width = w, height = h,
         units = "in", dpi = 600, compression = "lzw", bg = "white")
  ggsave(file.path(out_dir, paste0(name, ".png")), p, width = w, height = h,
         units = "in", dpi = 300, bg = "white")
}

outcome_key <- c(gdm          = "Gestational diabetes",
                 htn_disorder = "New-onset hypertensive disorder",
                 primary_cs   = "Primary cesarean",
                 ptb          = "Preterm birth",
                 sga          = "Small for gestational age",
                 lga          = "Large for gestational age")

pop_key <- c(Asian = "Asian", NonAsian = "Non-Asian", White = "White")
pop_col <- c("Asian" = "#D55E00", "Non-Asian" = "#0072B2", "White" = "#555555")
pop_lty <- c("Asian" = "solid",   "Non-Asian" = "solid",   "White" = "dashed")

base_theme <- theme_classic(base_size = 10) +
  theme(axis.text        = element_text(colour = "black"),
        strip.background = element_blank(),
        strip.text       = element_text(face = "bold", hjust = 0),
        legend.position  = "bottom",
        plot.background  = element_rect(colour = NA, fill = "white"))


## ---------------------------------------------------------------------------
## Figure 1. Flow of birth records (fig1_flow.csv from 07_figure_data_table1.sas)
## ---------------------------------------------------------------------------

fl <- read.csv(file.path(out_dir, "fig1_flow.csv"), stringsAsFactors = FALSE)
names(fl) <- tolower(names(fl))
N <- setNames(as.numeric(gsub(",", "", fl$n)), trimws(fl$item))

## reconciliation: stop rather than draw a figure whose counts do not add up
checks <- c(
  "US residents = all records - foreign residents" =
    N[["residents"]] == N[["all_records"]] - N[["excl_foreign"]],
  "singletons = US residents - plural births" =
    N[["singletons"]] == N[["residents"]] - N[["excl_plural"]],
  "valid BMI = singletons - BMI exclusions" =
    N[["valid_bmi"]] == N[["singletons"]] - N[["excl_bmi"]],
  "analytic = valid BMI - other exclusions" =
    N[["analytic"]] == N[["valid_bmi"]] - N[["excl_other"]],
  "Asian + non-Asian = analytic" =
    N[["asian"]] + N[["nonasian"]] == N[["analytic"]],
  "White within non-Asian" =
    N[["white"]] > 0 && N[["white"]] <= N[["nonasian"]],
  "all exclusions positive" =
    min(N[c("excl_foreign", "excl_plural", "excl_bmi", "excl_other")]) > 0)
if (!all(checks))
  stop("Figure 1 counts do not reconcile: ",
       paste(names(checks)[!checks], collapse = "; "))
message("Figure 1 counts reconcile.")

cn <- function(k) format(N[[k]], big.mark = ",", scientific = FALSE, trim = TRUE)

## boxes: x, y = lower-left corner (inches on an 8.6 x 7.4 canvas)
MX <- 0.5; MW <- 3.6; BH <- 0.5; cx <- MX + MW / 2
EX <- 4.55; EW <- 3.75
MY <- c(6.85, 5.85, 4.85, 3.85, 2.85)      # main column, top to bottom
EY <- MY[1:4] - 0.5                         # exclusion boxes, between them
bx <- data.frame(
  x = c(rep(MX, 5), rep(EX, 4), 0.4, 4.6, 4.6),
  y = c(MY, EY, 1.25, 1.25, 0.15),
  w = c(rep(MW, 5), rep(EW, 4), 3.0, 3.6, 3.6),
  h = c(rep(BH, 9), 0.95, 0.95, 0.75))
bx$text <- c(
  paste0("Birth records, United States, 2016–2023\n(NVSS natality files)  N = ", cn("all_records")),
  paste0("Births to US residents\nN = ", cn("residents")),
  paste0("Singleton births\nN = ", cn("singletons")),
  paste0("Valid prepregnancy BMI\nN = ", cn("valid_bmi")),
  paste0("Analytic sample\nN = ", cn("analytic"), " birth records"),
  paste0("Excluded: mother not a US resident\nn = ", cn("excl_foreign")),
  paste0("Excluded: plural births\nn = ", cn("excl_plural")),
  paste0("Excluded: missing or implausible BMI\n(outside 13.0–69.9 kg/m²)  n = ", cn("excl_bmi")),
  paste0("Excluded: missing maternal age, race/\nethnicity or nativity  n = ", cn("excl_other")),
  paste0("Non-Hispanic, single race\nn = ", cn("asian")),
  paste0("All other race/ethnicity groups\nn = ", cn("nonasian")),
  paste0("Sensitivity comparator: births to\nnon-Hispanic White mothers\nn = ", cn("white")))
bx$left <- c(rep(FALSE, 5), rep(TRUE, 4), rep(FALSE, 3))
bx$ty   <- bx$y + bx$h / 2 - c(rep(0, 9), 0.12, 0.12, 0)
heads <- data.frame(x = c(0.4 + 1.5, 4.6 + 1.8), y = 1.25 + 0.95 - 0.2,
                    text = c("Births to Asian mothers", "Births to all other mothers"))

## arrows (x, y, xend, yend) and plain connector lines
ar <- data.frame(
  x    = c(rep(cx, 4), rep(cx, 4), 1.9, 6.4, 6.4),
  y    = c(MY[1:4], EY + BH / 2, 2.6, 2.6, 1.25),
  xend = c(rep(cx, 4), rep(EX, 4), 1.9, 6.4, 6.4),
  yend = c(MY[2:5] + BH, EY + BH / 2, 1.25 + 0.95, 1.25 + 0.95, 0.15 + 0.75))
ln <- data.frame(x = c(cx, 1.9), y = c(MY[5], 2.6), xend = c(cx, 6.4), yend = c(2.6, 2.6))

p1 <- ggplot() +
  geom_rect(data = bx, aes(xmin = x, xmax = x + w, ymin = y, ymax = y + h),
            fill = NA, colour = "black", linewidth = 0.45) +
  geom_text(data = subset(bx, !left), aes(x = x + w / 2, y = ty, label = text),
            size = 3.2, lineheight = 1.05) +
  geom_text(data = subset(bx, left), aes(x = x + 0.1, y = ty, label = text),
            size = 3.2, lineheight = 1.05, hjust = 0) +
  geom_text(data = heads, aes(x = x, y = y, label = text), size = 3.3,
            fontface = "bold") +
  geom_segment(data = ln, aes(x = x, y = y, xend = xend, yend = yend),
               linewidth = 0.45) +
  geom_segment(data = ar, aes(x = x, y = y, xend = xend, yend = yend),
               linewidth = 0.45,
               arrow = arrow(length = unit(0.07, "in"), type = "closed")) +
  annotate("text", x = 0.4, y = 0.6, hjust = 0, size = 2.6, colour = "#333333",
           lineheight = 1.05,
           label = paste("Each outcome has its own denominator, excluding records with the",
                         "outcome not reported and: GDM, pre-existing diabetes (present or",
                         "not reported); hypertensive disorders, chronic hypertension (present",
                         "or not reported); primary cesarean, prior or unknown cesarean;",
                         "SGA/LGA, gestation outside 22-42 weeks or implausible birthweight.",
                         sep = "\n")) +
  coord_fixed(xlim = c(0, 8.6), ylim = c(0, 7.4), expand = FALSE) +
  theme_void() +
  theme(plot.background = element_rect(colour = NA, fill = "white"))

save_fig(p1, "Figure1", 8.6, 7.4)


## ---------------------------------------------------------------------------
## Figure 2. Unadjusted risk across BMI
## ---------------------------------------------------------------------------

cur <- read.csv(file.path(out_dir, "fig2_curves.csv"))
obs <- read.csv(file.path(out_dir, "fig2_observed.csv"))
names(cur) <- tolower(names(cur)); names(obs) <- tolower(names(obs))

keep_pops <- if (show_white) c("Asian", "NonAsian", "White") else c("Asian", "NonAsian")
cur <- subset(cur, pop %in% keep_pops)
obs <- subset(obs, pop %in% keep_pops)

prep <- function(d) {
  d$outcome <- factor(outcome_key[trimws(d$outcome)], levels = outcome_key)
  d$pop     <- factor(pop_key[trimws(d$pop)], levels = pop_key)
  d
}
cur <- prep(cur); obs <- prep(obs)

## Risk-matched BMI vs non-Asian mothers at BMI 25 (03_risk_matched_bmi.sas):
## Asian BMI at which Asian risk equals non-Asian risk at BMI 25. Where there is
## no supported intersection, an arrow runs to the edge of the common supported
## BMI range with the status as label.
rmb <- read.csv(file.path(out_dir, "risk_matched_bmi.csv"))
names(rmb) <- tolower(names(rmb))
rmb <- subset(rmb, trimws(comparator) == "NonAsian" & ref_bmi == 25 & int_no <= 1)
rm <- data.frame(
  outcome  = factor(outcome_key[trimws(rmb$outcome)], levels = outcome_key),
  ref_risk = rmb$ref_risk,
  bound    = rmb$n_int == 0,
  above    = grepl("above", rmb$status)
)
rm$eq_bmi <- ifelse(!rm$bound, rmb$bmi_int,
                    ifelse(rm$above, rmb$supp_lo, rmb$supp_hi))
rm$label  <- ifelse(!rm$bound, sprintf("%.1f", rmb$bmi_int),
                    ifelse(rm$above, "Asian risk higher\nthroughout",
                                     "Asian risk lower\nthroughout"))
stopifnot(!anyNA(rm$outcome), !anyNA(rm$eq_bmi))
## Label placement: right of BMI 25 both curves lie above the reference
## risk, so a label below and to the right of the marker is clear when it
## starts beyond BMI 25; otherwise the label sits below the middle of the
## dotted segment, between the line and the comparator curve.
right <- rm$eq_bmi + 0.8 >= 25
rm$lab_dx <- ifelse(right, 0.8, (25 - rm$eq_bmi) / 2)
rm$lab_hj <- ifelse(right, 0, 0.5)
rm$lab_vj <- ifelse(right, 1.3, 1.4)

## corner for the no-match note, from where the curves run at BMI >= 40
hi_right <- sapply(as.character(rm$outcome), function(o) {
  d <- cur[cur$outcome == o, ]
  max(d$hi[d$bmi >= 40]) > mean(range(c(d$lo, d$hi)))
})
rm$note_y  <- ifelse(hi_right, -Inf, Inf)
rm$note_vj <- ifelse(hi_right, -0.4, 1.3)

p2 <- ggplot(cur, aes(x = bmi, y = risk, colour = pop, fill = pop)) +
  geom_vline(xintercept = c(23, 25), colour = "grey80", linewidth = 0.3) +
  geom_point(data = obs, aes(x = bmi_mid, y = risk), size = 0.9,
             alpha = 0.45, shape = 16, show.legend = FALSE) +
  geom_ribbon(aes(ymin = lo, ymax = hi), alpha = 0.25, colour = NA,
              show.legend = FALSE) +
  geom_line(aes(linetype = pop), linewidth = 0.7) +
  ## horizontal segment from the non-Asian risk at BMI 25 to the Asian match
  geom_segment(data = subset(rm, !bound),
               aes(x = 25, xend = eq_bmi, y = ref_risk, yend = ref_risk),
               inherit.aes = FALSE, linetype = "dotted", linewidth = 0.5) +
  geom_segment(data = subset(rm, bound),
               aes(x = 25, xend = eq_bmi, y = ref_risk, yend = ref_risk),
               inherit.aes = FALSE, linetype = "dotted", linewidth = 0.5,
               arrow = arrow(length = unit(0.06, "in"), type = "closed")) +
  geom_point(data = subset(rm, !bound), aes(x = eq_bmi, y = ref_risk),
             inherit.aes = FALSE, shape = 21, size = 2, fill = "white",
             colour = "black", stroke = 0.6) +
  ## value label placed where neither curve runs (rule above)
  geom_label(data = subset(rm, !bound),
             aes(x = eq_bmi + lab_dx, y = ref_risk, label = label,
                 hjust = lab_hj, vjust = lab_vj),
             inherit.aes = FALSE, size = 2.6, label.size = 0,
             label.padding = unit(0.08, "lines"), fill = "white") +
  ## no supported intersection: note in the right-hand corner that the
  ## curves leave empty (bottom if they run high at BMI >= 40, else top)
  geom_text(data = subset(rm, bound),
            aes(x = Inf, y = note_y, vjust = note_vj,
                label = paste0("No match at BMI 25:\n",
                               sub("\n", " ", label))),
            inherit.aes = FALSE, size = 2.4, hjust = 1.02,
            lineheight = 0.9) +
  facet_wrap(~ outcome, ncol = 3, scales = "free_y") +
  scale_colour_manual(values = pop_col, name = NULL) +
  scale_fill_manual(values = pop_col, name = NULL) +
  scale_linetype_manual(values = pop_lty, name = NULL) +
  scale_x_continuous(breaks = seq(15, 45, 5)) +
  labs(x = expression("Prepregnancy body mass index (kg/m"^2*")"),
       y = "Unadjusted risk (%)",
       caption = paste0(
         "Open circle and dotted line: Asian BMI at which Asian risk equals the non-Asian risk at BMI 25\n",
         "(comparator BMI 25 only; matches to the non-Asian risk at BMI 30 are reported in the tables).\n",
         "Matches were sought only within the common supported BMI range (", sprintf("%.1f", min(rmb$supp_lo)), " to ",
         sprintf("%.1f", max(rmb$supp_hi)), " kg/m\u00b2); 'throughout' refers to this range.\n",
         "Curves are drawn within each group's 1st to 99th BMI percentile. Shading: pointwise 95% CI.")) +
  base_theme +
  theme(plot.caption = element_text(hjust = 0, size = 7.5, lineheight = 1.1))

save_fig(p2, "Figure2", 7.5, 5.2)


## ---------------------------------------------------------------------------
## Figure 3. Sensitivity vs share flagged (classification_auc.sas, Table 1)
## ---------------------------------------------------------------------------

cls <- read.csv(file.path(out_dir, "classification.csv"))
names(cls) <- tolower(names(cls))
cls <- subset(cls, trimws(tbl) == "1 Performance" &
                   trimws(metric) %in% c("Sensitivity", "Flagged (%)"))
cls$pop <- sub(" BMI >=.*$", "", trimws(cls$grp))
cls$cut <- ifelse(grepl(">=23", cls$grp), "\u226523", "\u226525")
f3 <- reshape(cls[, c("outcome", "pop", "cut", "metric", "est")],
              idvar = c("outcome", "pop", "cut"), timevar = "metric",
              direction = "wide")
names(f3)[names(f3) == "est.Sensitivity"] <- "sens"
names(f3)[names(f3) == "est.Flagged (%)"] <- "flagged"
f3$outcome <- trimws(f3$outcome)
stopifnot(nrow(f3) == 30)   # 5 outcomes x 3 populations x 2 cut-offs
f3 <- prep(f3)
f3w <- reshape(f3, idvar = c("outcome", "pop"), timevar = "cut",
               direction = "wide", v.names = c("flagged", "sens"))
names(f3w) <- sub("\u2265", "", names(f3w))

p3 <- ggplot(f3, aes(x = flagged, y = sens, colour = pop)) +
  geom_abline(slope = 1, intercept = 0, colour = "grey85", linewidth = 0.3) +
  ## arrows stop short of the >=23 point so the point stays visible;
  ## White mothers dashed so they can be told apart where arrows overlap
  geom_segment(data = f3w, aes(x = flagged.25, y = sens.25,
                               xend = flagged.25 + 0.88 * (flagged.23 - flagged.25),
                               yend = sens.25 + 0.88 * (sens.23 - sens.25),
                               linetype = pop),
               arrow = arrow(length = unit(0.06, "in"), type = "closed"),
               linewidth = 0.55, show.legend = FALSE) +
  geom_point(aes(shape = cut), size = 2, fill = "white", stroke = 0.7) +
  facet_wrap(~ outcome, ncol = 3) +
  scale_colour_manual(values = pop_col, name = NULL) +
  scale_shape_manual(values = c(16, 21), name = "BMI cut-off") +
  scale_linetype_manual(values = pop_lty, guide = "none") +
  coord_cartesian(xlim = c(30, 75), ylim = c(35, 90)) +
  labs(x = "Records flagged (%)", y = "Sensitivity (%)",
       caption = paste("Arrows run from the BMI \u226525 cut-off to \u226523 (White mothers dashed).",
                       "Grey diagonal: sensitivity equal to the share flagged (no discrimination).")) +
  base_theme +
  theme(plot.caption = element_text(hjust = 0, size = 8))

save_fig(p3, "Figure3", 7.5, 5.2)


## ---------------------------------------------------------------------------
## eFigure. Asian subgroups (sensitivity_analyses.sas, Part 4)
## ---------------------------------------------------------------------------

sg_levels <- c("Asian Indian", "Filipino", "Other Asian", "Korean",
               "Vietnamese", "Japanese", "Chinese", "All Asian")

## Subgroup results (05_adjusted_and_subgroups.sas, Part 4). Share flagged is
## taken from the hypertensive-disorder rows (records with a valid HTN value),
## as are the non-Asian reference lines.
sgr <- read.csv(file.path(out_dir, "asian_subgroups.csv"))
names(sgr) <- tolower(names(sgr))
sgr$grp <- trimws(sgr$grp); sgr$outcome <- trimws(sgr$outcome)
sgr$grp[sgr$grp == "Asian all"] <- "All Asian"
pick <- function(o, v) {
  d <- subset(sgr, outcome == o & grp %in% sg_levels)
  d[match(sg_levels, d$grp), v]
}
sg <- data.frame(
  group   = rep(sg_levels, times = 3),
  measure = rep(c("Records flagged (%)", "Sensitivity, gestational diabetes (%)",
                  "Sensitivity, hypertensive disorder (%)"), each = 8),
  v23 = c(pick("htn_disorder", "flag23"), pick("gdm", "sens23"),
          pick("htn_disorder", "sens23")),
  v25 = c(pick("htn_disorder", "flag25"), pick("gdm", "sens25"),
          pick("htn_disorder", "sens25"))
)
stopifnot(!anyNA(sg$v23), !anyNA(sg$v25))
sg$group <- factor(sg$group, levels = rev(sg_levels))
non <- function(o, v) subset(sgr, outcome == o & grp == "NonAsian")[[v]]
ref25 <- data.frame(measure = unique(sg$measure),   # non-Asian at >=25
                    ref = c(non("htn_disorder", "flag25"), non("gdm", "sens25"),
                            non("htn_disorder", "sens25")))

sgl <- rbind(data.frame(sg[, 1:2], cut = "\u226523", value = sg$v23),
             data.frame(sg[, 1:2], cut = "\u226525", value = sg$v25))

pe <- ggplot(sgl, aes(x = value, y = group)) +
  geom_vline(data = ref25, aes(xintercept = ref), colour = pop_col["Non-Asian"],
             linetype = "dashed", linewidth = 0.4) +
  geom_line(aes(group = group), colour = "grey70", linewidth = 0.6) +
  geom_point(aes(shape = cut), size = 2, colour = pop_col["Asian"],
             fill = "white", stroke = 0.7) +
  facet_wrap(~ measure, ncol = 3, scales = "free_x") +
  scale_shape_manual(values = c(16, 21), name = "BMI cut-off") +
  labs(x = NULL, y = NULL,
       caption = "Dashed line: non-Asian mothers at BMI \u226525.") +
  base_theme +
  theme(plot.caption = element_text(hjust = 0, size = 8))

save_fig(pe, "eFigure_subgroups", 8, 3.6)
