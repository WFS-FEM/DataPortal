# Issue #15 checklist: the GIF animation

The verification of the plan (`issue15-gif-animation-plan.md`, section 7), filled in as the steps complete. "checked" names the evidence (a test count, a row of `gif_measurements.csv`, a file under `figures/`, a headless Chrome page); the items that need a hand on the mouse are Holden's and say so.

| # | item | result |
|---|---|---|
| 1 | The tests pass (`Rscript -e 'testthat::test_dir("tests/testthat")'`; 877 assertions before this issue) | |
| 2 | The encoder is chosen from measurements of gifski and of magick (time, memory, size), and the choice is recorded with the table (E4) | |
| 3 | Every frame is the map of its month with the total exposure series as an inset: a line over time, the month marked by a thick red line, a white background without the satellite eras | |
| 4 | The map of a frame outside the inset is the main panel as it renders alone | |
| 5 | `draw_series()` with its defaults draws what it drew before: the cached series images are unchanged | |
| 6 | The animation carries its provenance in the way Holden chose (a closing frame, or a strip under every frame) | |
| 7 | A range of months is one GIF under its name (`redtide_201801-201812.gif`; `_red` for the red palette): the frame count, the frame rate, the loop | |
| 8 | A request that cannot be made is refused with its reason (one month, a reversed range, a month outside the record, an unknown palette, no encoder installed) | |
| 9 | The animation is offered only where the encoder is installed (E5) | |
| 10 | The command-line script writes the samples under `figures/` | |
| 11 | The cache is untouched by the exports: the pre-render reports every month up to date in both palettes | |
| 12 | The dialog offers the animation, and the download link returns a GIF under its name (headless Chrome) | |
| 13 | The GIF arrives from the dialog and plays, in both palettes | Holden's |
