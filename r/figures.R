## figures_v2.R
##
## Project : Does a BMI cut-off of 23 kg/m2 identify higher-risk Asian mothers?
##           Risk and classification performance for maternal and perinatal
##           outcomes in a US population-based cross-sectional study, 2016-2023
## Purpose : Figure 2  risk across BMI, Asian vs non-Asian, with the
##                     risk-matched BMI marked
##           Figure 3  sensitivity vs share of records flagged at BMI >=23
##                     and >=25, by population
##           eFigure   Asian subgroups: share flagged and sensitivity
## Input   : fig2_curves.csv and fig2_observed.csv from
##           figures_tables_data.sas; Figure 3 and eFigure values are
##           entered below from classification_auc.sas and
##           sensitivity_analyses.sas (Part 4)
## Output  : .tiff (600 dpi) and .png
## Software: R 4.x, ggplot2

library(ggplot2)

## Folder that holds fig2_curves.csv and fig2_observed.csv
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
                 htn_disorder = "Hypertensive disorder",
                 primary_cs   = "Primary caesarean",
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

## Risk-matched BMI vs non-Asian mothers at BMI 25 (from the simulation run):
## Asian BMI at which Asian risk equals non-Asian risk at BMI 25.
## GDM: Asian risk exceeds the reference across the whole Asian range.
rm <- data.frame(
  outcome  = factor(outcome_key[c("gdm", "htn_disorder", "primary_cs", "ptb")],
                    levels = outcome_key),
  ref_risk = c(4.84, 6.50, 18.46, 7.29),
  eq_bmi   = c(16.6, 26.9, 19.1, 24.9),
  label    = c("Asian risk higher\nat every BMI", "26.9", "19.1", "24.9"),
  bound    = c(TRUE, FALSE, FALSE, FALSE)
)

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
  geom_label(data = subset(rm, !bound), aes(x = eq_bmi, y = ref_risk, label = label),
             inherit.aes = FALSE, size = 2.6, vjust = 1.4, label.size = 0,
             label.padding = unit(0.08, "lines"), fill = "white") +
  geom_label(data = subset(rm, bound), aes(x = eq_bmi, y = ref_risk, label = label),
             inherit.aes = FALSE, size = 2.6, vjust = -0.3, hjust = 0,
             label.size = 0, label.padding = unit(0.08, "lines"),
             fill = "white", lineheight = 0.9) +
  facet_wrap(~ outcome, ncol = 3, scales = "free_y") +
  scale_colour_manual(values = pop_col, name = NULL) +
  scale_fill_manual(values = pop_col, name = NULL) +
  scale_linetype_manual(values = pop_lty, name = NULL) +
  scale_x_continuous(breaks = seq(15, 45, 5)) +
  labs(x = expression("Prepregnancy body mass index (kg/m"^2*")"),
       y = "Unadjusted risk (%)") +
  base_theme

save_fig(p2, "Figure2", 7.5, 5.2)


## ---------------------------------------------------------------------------
## Figure 3. Sensitivity vs share flagged (classification_auc.sas, Table 1)
## ---------------------------------------------------------------------------

f3 <- data.frame(
  outcome = rep(c("gdm", "htn_disorder", "primary_cs", "ptb", "lga"), each = 6),
  pop     = rep(rep(c("Asian", "NonAsian", "White"), each = 2), times = 5),
  cut     = rep(c("≥23", "≥25"), times = 15),
  flagged = c(52.51, 34.57, 71.85, 57.25, 67.42, 52.03,
              52.83, 34.94, 72.04, 57.52, 67.58, 52.25,
              50.97, 33.17, 70.41, 55.48, 66.08, 50.41,
              52.83, 34.94, 72.04, 57.52, 67.58, 52.24,
              52.82, 34.93, 72.03, 57.51, 67.58, 52.24),
  sens    = c(66.97, 49.23, 87.40, 78.21, 84.16, 74.23,
              72.33, 55.77, 84.43, 73.88, 82.81, 71.50,
              57.08, 38.92, 78.04, 65.02, 74.98, 61.21,
              59.54, 42.20, 74.07, 61.54, 69.82, 56.59,
              69.07, 51.41, 82.34, 70.04, 78.97, 65.46)
)
f3 <- prep(f3)
f3w <- reshape(f3, idvar = c("outcome", "pop"), timevar = "cut",
               direction = "wide", v.names = c("flagged", "sens"))
names(f3w) <- sub("≥", "", names(f3w))

p3 <- ggplot(f3, aes(x = flagged, y = sens, colour = pop)) +
  geom_abline(slope = 1, intercept = 0, colour = "grey85", linewidth = 0.3) +
  geom_segment(data = f3w, aes(x = flagged.25, y = sens.25,
                               xend = flagged.23, yend = sens.23),
               arrow = arrow(length = unit(0.07, "in"), type = "closed"),
               linewidth = 0.6) +
  geom_point(aes(shape = cut), size = 2, fill = "white", stroke = 0.7) +
  facet_wrap(~ outcome, ncol = 3) +
  scale_colour_manual(values = pop_col, name = NULL) +
  scale_shape_manual(values = c(16, 21), name = "BMI cut-off") +
  coord_cartesian(xlim = c(30, 75), ylim = c(35, 90)) +
  labs(x = "Records flagged (%)", y = "Sensitivity (%)",
       caption = paste("Arrows run from the BMI \u226525 cut-off to \u226523.",
                       "Grey diagonal: sensitivity equal to the share flagged (no discrimination).")) +
  base_theme +
  theme(plot.caption = element_text(hjust = 0, size = 8))

save_fig(p3, "Figure3", 7.5, 5.2)


## ---------------------------------------------------------------------------
## eFigure. Asian subgroups (sensitivity_analyses.sas, Part 4)
## ---------------------------------------------------------------------------

sg_levels <- c("Asian Indian", "Filipino", "Other Asian", "Korean",
               "Vietnamese", "Japanese", "Chinese", "All Asian")

sg <- data.frame(
  group   = rep(sg_levels, times = 3),
  measure = rep(c("Records flagged (%)", "Sensitivity, gestational diabetes (%)",
                  "Sensitivity, hypertensive disorder (%)"), each = 8),
  v23 = c(63.78, 62.53, 62.50, 40.95, 37.12, 35.44, 33.16, 52.83,
          76.50, 75.56, 77.61, 58.11, 48.02, 49.61, 43.66, 66.97,
          75.24, 78.36, 78.15, 63.32, 60.93, 63.22, 56.45, 72.33),
  v25 = c(43.57, 43.79, 44.75, 24.08, 21.23, 20.48, 17.66, 34.94,
          57.23, 58.74, 61.52, 41.05, 30.55, 34.96, 25.86, 49.23,
          58.08, 62.45, 63.83, 46.04, 42.66, 46.99, 37.57, 55.77)
)
sg$group <- factor(sg$group, levels = rev(sg_levels))
ref25 <- data.frame(measure = unique(sg$measure),
                    ref = c(57.52, 78.21, 73.88))   # non-Asian at >=25

sgl <- rbind(data.frame(sg[, 1:2], cut = "≥23", value = sg$v23),
             data.frame(sg[, 1:2], cut = "≥25", value = sg$v25))

pe <- ggplot(sgl, aes(x = value, y = group)) +
  geom_vline(data = ref25, aes(xintercept = ref), colour = pop_col["Non-Asian"],
             linetype = "dashed", linewidth = 0.4) +
  geom_line(aes(group = group), colour = "grey70", linewidth = 0.6) +
  geom_point(aes(shape = cut), size = 2, colour = pop_col["Asian"],
             fill = "white", stroke = 0.7) +
  facet_wrap(~ measure, ncol = 3, scales = "free_x") +
  scale_shape_manual(values = c(16, 21), name = "BMI cut-off") +
  labs(x = NULL, y = NULL,
       caption = "Dashed line: non-Asian mothers at BMI ≥25.") +
  base_theme +
  theme(plot.caption = element_text(hjust = 0, size = 8))

save_fig(pe, "eFigure_subgroups", 8, 3.6)
