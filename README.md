<div align="center">

# Are number-one songs more cheerful?

**An analysis in R of every song on the Billboard Hot 100 from 1958 to 2021.**

[![CI](https://github.com/MacMbizo/data-analysis-using-R/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/MacMbizo/data-analysis-using-R/actions/workflows/ci.yml)
[![Version](https://img.shields.io/badge/version-1.0.0-2563eb)](CHANGELOG.md)
[![R](https://img.shields.io/badge/R-4.5-276DC3?logo=r&logoColor=white)](#run-it)
[![Licence: AGPL-3.0](https://img.shields.io/badge/licence-AGPL--3.0-blue)](LICENSE)

[The answer](#the-answer) · [How it was done](#how-it-was-done) · [Limits](#limits) · [Run it](#run-it)

</div>

## The answer

**Slightly, but not because they are number ones.** Songs that reached number one score a little higher for cheerfulness (0.62 against 0.60, on a scale from 0 to 1).
Compare songs from the *same year*, though, and the difference disappears.

![Line chart of average cheerfulness by decade. Both groups fall from about 0.67 in the 1960s and 1970s. Number ones sit below other hits in the 1980s and 1990s, and above them in the 2000s and 2010s.](docs/valence-by-decade.png)

- **Hits have become less cheerful.** The average fell from about 0.66 in the 1980s to 0.48 in the 2010s.
- **The pattern flips.** In the 1980s number ones were *less* cheerful than other hits. In the 2000s and 2010s they were *more* cheerful.
- **The era was hiding in the average.** A bigger share of songs reached number one in the earlier, more cheerful decades, which lifts the overall figure for number ones.

| | Difference in cheerfulness | 95% interval | p-value |
|---|---|---|---|
| All songs together | +0.021 | 0.006 to 0.037 | 0.008 |
| Songs from the same year | +0.004 | −0.010 to 0.019 | 0.57 |

![Box plots of cheerfulness for songs that reached number one and songs that never did. The two boxes overlap almost completely.](docs/valence-overall.png)

The full output, decade by decade, is in [`docs/results.txt`](docs/results.txt).

## How it was done

1. **Data:** 29,389 songs, 1,124 of them number ones, joined to Spotify's audio scores. "Cheerfulness" is Spotify's *valence*: how positive a song sounds.
2. **First question:** Welch's t-test between songs that reached number one and songs that didn't.
3. **Second question:** a linear model with the year each song first charted, so that songs are compared only with others from their own time.
4. **By decade:** the same t-test in each decade. The 1980s, 2000s and 2010s differences remain after allowing for eight tests (Bonferroni).

The first version, from September 2023, stopped at step 2 and found the small overall difference. Its numbers were reproduced exactly before the analysis was extended.

## Limits

- Spotify's score is a computer's estimate of how a song sounds. It ignores the words.
- Songs without a score are left out: 11% of number ones and 18% of the others.
- It shows a pattern, not a cause. Nothing here says a cheerful song is more likely to reach number one.

## Run it

You need [R](https://cran.r-project.org/) 4.1 or newer and four packages:

```r
install.packages(c("dplyr", "readr", "ggplot2", "lubridate"))
```

```bash
Rscript analysis.R
```

The first run downloads about 56 MB into `data/` and checks that it arrived complete. It then prints the results and redraws the charts in `docs/`. Without installing R:

```bash
docker run --rm -v "$PWD:/work" -w /work rocker/tidyverse:4.5 Rscript analysis.R
```

## Data and licence

The data comes from [TidyTuesday, 14 September 2021](https://github.com/rfordatascience/tidytuesday/tree/main/data/2021/2021-09-14), collected by Sean Miller from Billboard and Spotify.
It isn't stored here. The code is under [AGPL-3.0](LICENSE), by MacDonald Mbizo.
