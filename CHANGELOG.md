# Changelog

## [1.0.0] - 2026-12-26

The first numbered version. The original analysis is from September 2023.

### Added
- Comparison of songs from the same year and by decade, which changes the conclusion.
- Two finished charts, a README with the findings, and a check that repeats the analysis.
- The script downloads its own data and refuses an incomplete file.

### Fixed
- The script stopped on a fresh start because it never loaded its packages.
- The chart's theme was never applied, because of a missing `+`.
- Songs listed twice in the audio data were counted twice. This moves the overall difference from 0.020 to 0.021.

### Changed
- `Script.R` is now `analysis.R`.
