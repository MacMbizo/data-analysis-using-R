# Are number-one songs more cheerful?
#
# Compares the "valence" (Spotify's 0 to 1 score for how positive a song sounds) of songs that
# reached number one on the Billboard Hot 100 with songs that charted but never got there.
#
# Run it with:  Rscript analysis.R
# It downloads the data once into data/, prints the results, and saves the charts in docs/.

suppressPackageStartupMessages({
  library(dplyr)
  library(readr)
  library(ggplot2)
  library(lubridate)
})

# --- Data ---------------------------------------------------------------------------------------

source_url <- "https://raw.githubusercontent.com/rfordatascience/tidytuesday/main/data/2021/2021-09-14"
options(timeout = 300)
dir.create("data", showWarnings = FALSE)
dir.create("docs", showWarnings = FALSE)

# Fingerprints of the complete files, so a download that was cut short is refused.
fingerprints <- c(
  billboard = "150e978f146c70225dc10a9376ece44d",
  audio_features = "cde77fb86ca73fc22c261ee19842a54f"
)

load_table <- function(name) {
  path <- file.path("data", paste0(name, ".csv"))
  if (!file.exists(path)) {
    part <- paste0(path, ".part")
    download.file(file.path(source_url, paste0(name, ".csv")), part, mode = "wb", quiet = TRUE)
    file.rename(part, path)
  }
  if (tools::md5sum(path) != fingerprints[[name]]) {
    stop(path, " is incomplete or has changed. Delete it and run the script again.")
  }
  read_csv(path, show_col_types = FALSE, guess_max = 50000)
}

billboard <- load_table("billboard")
beats <- load_table("audio_features")

# One row per song: did it ever reach number one, and when did it first chart?
songs <- billboard %>%
  mutate(week_id = mdy(week_id)) %>%
  group_by(song_id) %>%
  summarise(no1 = min(week_position) == 1, first_week = min(week_id), .groups = "drop") %>%
  mutate(decade = 10 * (year(first_week) %/% 10))

# Some songs are listed more than once in the audio data. Keep one row each, so none counts twice.
beats <- beats %>%
  arrange(song_id, is.na(valence)) %>%
  distinct(song_id, .keep_all = TRUE)

tracks <- songs %>% left_join(select(beats, song_id, valence), by = "song_id")
stopifnot(nrow(tracks) == nrow(songs), !anyDuplicated(tracks$song_id))

scored <- tracks %>%
  filter(!is.na(valence)) %>%
  mutate(group = if_else(no1, "Reached number one", "Never number one"))
stopifnot(all(between(scored$valence, 0, 1)))

# --- Question 1: is there a difference overall? ---------------------------------------------------

overall <- t.test(valence ~ no1, data = scored)
means <- tapply(scored$valence, scored$no1, mean)
effect_size <- diff(means) / sqrt(mean(tapply(scored$valence, scored$no1, var)))

# --- Question 2: is it really about being number one, or about when the song came out? -----------
# Chart music has become less cheerful over the years, so compare songs from the same year.

same_year <- lm(valence ~ no1 + factor(year(first_week)), data = scored)
year_result <- c(coef(same_year)["no1TRUE"], confint(same_year)["no1TRUE", ])
year_p <- coef(summary(same_year))["no1TRUE", "Pr(>|t|)"]

by_decade <- scored %>%
  group_by(decade) %>%
  summarise(
    number_ones = sum(no1),
    others = sum(!no1),
    mean_no1 = mean(valence[no1]),
    mean_other = mean(valence[!no1]),
    difference = mean_no1 - mean_other,
    low = -t.test(valence ~ no1)$conf.int[2],
    high = -t.test(valence ~ no1)$conf.int[1],
    p_value = t.test(valence ~ no1)$p.value
  )

# --- Results --------------------------------------------------------------------------------------

no_score <- tapply(is.na(tracks$valence), tracks$no1, mean)
report <- c(
  sprintf("Songs: %s (%s number ones), %s to %s", format(nrow(tracks), big.mark = ","),
          format(sum(tracks$no1), big.mark = ","), min(songs$first_week), max(mdy(billboard$week_id))),
  sprintf("Without a cheerfulness score, left out: %.0f%% of number ones, %.0f%% of the others",
          100 * no_score[["TRUE"]], 100 * no_score[["FALSE"]]),
  "",
  sprintf("Mean valence: number ones %.3f, others %.3f", means[["TRUE"]], means[["FALSE"]]),
  sprintf("Difference: %.3f (95%% interval %.3f to %.3f), p = %.3f, effect size d = %.2f",
          diff(means), -overall$conf.int[2], -overall$conf.int[1], overall$p.value, effect_size),
  sprintf("Comparing songs from the same year: %.3f (95%% interval %.3f to %.3f), p = %.2f",
          year_result[1], year_result[2], year_result[3], year_p),
  "",
  "Decade  Number ones  Others  Difference  95% interval       p",
  sprintf("%ds   %11d  %6d  %+10.3f  %+.3f to %+.3f  %.4f", by_decade$decade, by_decade$number_ones,
          by_decade$others, by_decade$difference, by_decade$low, by_decade$high, by_decade$p_value)
)
writeLines(report)
writeLines(report, file.path("docs", "results.txt"))

# --- Charts ---------------------------------------------------------------------------------------

colours <- c("Reached number one" = "#f47230", "Never number one" = "#257de0")
source_note <- "Data: Billboard Hot 100 and Spotify, through TidyTuesday (14 September 2021)"
theme_set(
  theme_minimal(base_size = 13) +
    theme(
      plot.background = element_rect(fill = "white", colour = NA),
      plot.title = element_text(face = "bold", colour = "#191919"),
      plot.title.position = "plot",
      plot.subtitle = element_text(colour = "#666666", margin = margin(b = 14)),
      plot.caption = element_text(colour = "#666666", size = 9),
      axis.text = element_text(colour = "#666666"),
      axis.title = element_text(colour = "#666666"),
      panel.grid.minor = element_blank(),
      panel.grid.major.x = element_blank(),
      legend.position = "top",
      legend.justification = "left"
    )
)

# The 2020s hold only 13 number ones, too few to draw a line to.
decade_means <- scored %>%
  filter(decade >= 1960, decade <= 2010) %>%
  group_by(decade, group) %>%
  summarise(mean = mean(valence), error = 1.96 * sd(valence) / sqrt(n()), .groups = "drop")

by_decade_chart <- ggplot(decade_means, aes(decade, mean, colour = group)) +
  geom_linerange(aes(ymin = mean - error, ymax = mean + error), linewidth = 0.8, alpha = 0.5,
                 position = position_dodge(width = 1.2)) +
  geom_line(linewidth = 0.9, position = position_dodge(width = 1.2)) +
  geom_point(size = 3, position = position_dodge(width = 1.2)) +
  scale_colour_manual(values = colours, name = NULL) +
  scale_x_continuous(breaks = seq(1960, 2010, 10), labels = function(x) paste0(x, "s")) +
  labs(
    title = "Hit songs have grown less cheerful since the 1980s",
    subtitle = "Average valence (0 = sad, 1 = cheerful) by the decade a song first charted, with 95% intervals.\nThe scale does not start at zero.",
    x = NULL, y = "Average valence", caption = source_note
  )
ggsave(file.path("docs", "valence-by-decade.png"), by_decade_chart, width = 9, height = 5.4, dpi = 150)

box_chart <- ggplot(scored, aes(x = valence, y = group, fill = group)) +
  geom_boxplot(width = 0.5, colour = "#191919", linewidth = 0.4, show.legend = FALSE) +
  scale_fill_manual(values = colours) +
  labs(
    title = "Overall, the two groups look almost the same",
    subtitle = "Each box holds the middle half of the songs. The line inside is the middle song.",
    x = "Valence (0 = sad, 1 = cheerful)", y = NULL, caption = source_note
  ) +
  theme(panel.grid.major.y = element_blank(), panel.grid.major.x = element_line(colour = "#e6e6e6"))
ggsave(file.path("docs", "valence-overall.png"), box_chart, width = 9, height = 3.6, dpi = 150)
