## Box plots of the field median number of valid April-June STaPL observations, by year (reviewer comment R3.2).
## Input: output_linear_1999_2023/19_stapl_field_year_obs_number.rds (built by
##        code_linear_1999_2023/19_ols_low_till_linear_obs_number_robustness.R); all fields in the 9 states with
##        classified pixels (fields with no pixels have no observation number and are left out).
## Boxes: 25th-75th percentile, line = median, whiskers = most extreme value within 1.5 IQR, dot = mean;
## outliers not drawn (tens of millions of points).
## -> visualization_1999_2023/output/FigS_obs_number_boxplot_by_year.{png,pdf} and the per-year statistics CSV.
suppressMessages({library(data.table); library(ggplot2)})

args <- grep("^--file=", commandArgs(FALSE), value = TRUE)
here <- if (length(args)) dirname(normalizePath(sub("^--file=", "", args[1]))) else getwd()
root <- normalizePath(file.path(here, ".."))
out_dir <- file.path(root, "visualization_1999_2023", "output")
dir.create(out_dir, showWarnings = FALSE, recursive = TRUE)

obs <- readRDS(file.path(root, "output_linear_1999_2023", "19_stapl_field_year_obs_number.rds"))
obs <- obs[!is.na(obs_n), .(year, obs_n)]

st <- obs[, {
  q <- quantile(obs_n, c(0.25, 0.5, 0.75), names = FALSE)
  iqr <- q[3] - q[1]
  .(n = .N, mean = mean(obs_n), p25 = q[1], median = q[2], p75 = q[3],
    whisker_low = min(obs_n[obs_n >= q[1] - 1.5 * iqr]),
    whisker_high = max(obs_n[obs_n <= q[3] + 1.5 * iqr]))
}, by = year][order(year)]
fwrite(st, file.path(out_dir, "FigS_obs_number_boxplot_by_year_stats.csv"))
print(st)

blue <- "#2a78d6"; ink <- "#0b0b0b"; ink2 <- "#52514e"; grid <- "#e1e0d9"
## lines sit between years so they never cross a box; each marks the first season affected
events <- data.table(x = c(1998.5, 2002.5, 2012.5, 2021.5),
                     lab = c("Landsat 7 launch\n(Apr 1999)", "Landsat 7 SLC\nfailure (May 2003)",
                             "Landsat 8\n(from 2013)", "Landsat 9\n(from 2022)"))
ytop <- max(st$whisker_high) * 1.12

p <- ggplot(st, aes(x = year)) +
  geom_vline(data = events, aes(xintercept = x), colour = ink2, linewidth = 0.3, linetype = "dashed") +
  geom_text(data = events, aes(x = x + 0.25, y = ytop, label = lab), hjust = 0, vjust = 1,
            size = 2.6, colour = ink2, lineheight = 0.9) +
  geom_boxplot(aes(group = year, ymin = whisker_low, lower = p25, middle = median, upper = p75, ymax = whisker_high),
               stat = "identity", width = 0.62, fill = scales::alpha(blue, 0.22), colour = blue, linewidth = 0.45) +
  geom_point(aes(y = mean), shape = 21, size = 1.6, fill = "white", colour = blue, stroke = 0.6) +
  scale_x_continuous(breaks = seq(1999, 2023, 2), expand = expansion(add = 0.6)) +
  scale_y_continuous(limits = c(0, ytop), breaks = scales::breaks_pretty(6), expand = expansion(mult = c(0, 0.01))) +
  labs(x = NULL, y = "Median Apr-Jun observations per field",
       title = "Valid April-June Landsat observations per field, 1999-2023",
       subtitle = "Box: 25th-75th percentile; line: median; whiskers: 1.5 IQR; open dot: mean. Outliers not shown.") +
  theme_minimal(base_size = 10) +
  theme(panel.grid.major.x = element_blank(), panel.grid.minor = element_blank(),
        panel.grid.major.y = element_line(colour = grid, linewidth = 0.3),
        axis.text = element_text(colour = ink2), axis.title.y = element_text(colour = ink2),
        plot.title = element_text(colour = ink, face = "bold", size = 11),
        plot.subtitle = element_text(colour = ink2, size = 8.5),
        plot.background = element_rect(fill = "white", colour = NA))

ggsave(file.path(out_dir, "FigS_obs_number_boxplot_by_year.png"), p, width = 7.5, height = 4, dpi = 300)
ggsave(file.path(out_dir, "FigS_obs_number_boxplot_by_year.pdf"), p, width = 7.5, height = 4)
message("Saved to ", out_dir)
