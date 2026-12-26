# PDF trial

Done on 25 December 2026, with 13 PDFs from 9 sources. The question was how much of a chart Labra can read from a PDF.

**This was the trial, before the app could open PDFs.** What it reads now is in the [roadmap](ROADMAP.md), under phase 5. One number below was wrong: chart G has 2,329 full stitches, not 2,423.

Many of the patterns belong to others, so this page calls them chart A to chart I.

## In brief

- **Symbols: very good.** 11 of the 13 charts were read. Wherever we could compare, not one square was wrong.
- **Backstitch: good.** Lines come out with their exact position and colour, also slanted ones.
- **Thread lists: half solved.** They work if the list uses the same symbols as the chart. If not, the app has to compare pictures, or ask you.
- **Two PDFs failed:** one has two charts on a page, and one is a single picture.
- **Speed is no problem.** The 80 chart pages of chart A take 2.5 seconds on this PC.

**So PDF import is worth building.** It will need a check screen, because no PDF says everything.

## Results

| PDF | Made with | Squares | Checked against | Threads found |
|---|---|---|---|---|
| Chart A, 80 pages | Cstitch | 129,600 of 129,600 right | The OXS file | 0 of 294 |
| Chart B | Pattern Maker file, unknown PDF program | 4,677 of 4,677 | The counts printed in the PDF, for all 49 symbols | 41 of 49. The other 8 are blends |
| Floral teacup | Stitch Studio | 3,179 of 3,179 right | The OXS file | 6 of 7, and 1 wrong |
| Piggies, colour | Embroiderly | 1,000 of 1,000 right, and all 1,105 backstitches | The OXS file | 3 of 4 |
| Piggies, black and white | Embroiderly | 840 of 1,000 right. **The PDF has no symbol for the other 160** | The OXS file | 3 of 4 |
| `stitches test` | Bizzilla | 236 of 236 right, and all 24 backstitches | The OXS file | All 3 |
| Chart C | InDesign, drawn shapes | 740, 713 and 311 | The counts printed in the PDF | 2 of 3 |
| Chart D, 4 pages of A3 | Cross Stitch Professional | 49,396 | Nothing to compare with. The pages agree with each other | 36 of 54, not checked |
| Chart E | A magazine, InDesign | 458, in 34 × 30 | The printed size | 0 of 9 |
| Chart F | A magazine, InDesign | 1,821, in 40 × 57 | The printed size | 0 of 18 |
| Chart G | A shop, InDesign | 2,423, in 71 × 71 | The printed size | All 3 |
| Chart H | A magazine, InDesign | **Failed:** two charts on one page were mixed up | By eye | 0 |
| Chart I | A shop, Photoshop | **Failed:** the page is one picture | By eye | 0 |

Four practice files from the StitchHaven project showed more layouts. Two were read. One has its symbols and its squares on separate pages, which we can't join yet. In the last, an overview was taken for a part of the chart.

## What works, and how

| Problem | Solution |
|---|---|
| Where are the squares? | Evenly spaced lines. If there are only a few, evenly spaced coloured squares or pictures |
| What is a symbol? | A character with its font, a drawn shape, pen strokes with their place in the square, or a small picture. A square with only a colour counts too |
| Which page goes where? | The numbers along the edge |
| Overlapping pages | Squares with the same number are the same square. In all PDFs together, only a handful differed between two pages |
| Charts printed sideways | The numbers are turned too (Cstitch) |
| Numbers that count from the middle | Both sides then agree on where the middle is (chart D and the magazines) |
| Backstitch or grid? | Grid lines are long and in the same places. Everything else is a stitch |

## What phase 5 still has to solve

1. **Thread lists with other symbols.** Cstitch and the magazine print the symbols in the list in another font or size. The app must compare what they look like.
2. **Blends**, which take two rows in the list.
3. **Several charts on one page,** and the same chart twice (chart C, in colour and in black and white).
4. **Part stitches.** We see that there are several symbols in a square, but not yet which stitches they are. Some PDFs don't say it at all.
5. **Which thread a line has.** The list shows a sample of each line. The trial didn't read those.
6. **Symbols and squares on separate pages.**
7. **PDFs that are one picture.** Clean ones like chart I could be read by the colour of each square. Scans and photos of paper are much harder, and aren't planned.
8. **Missing symbols,** as in the black and white Piggies. The app can't know about these, so you must be able to add stitches or correct them.

## What this means for the app

- The check screen after import shows each symbol with its number of stitches and the thread that the app found. You correct only what's wrong.
- If the PDF prints the counts, the app compares them by itself. That's the best proof that everything was read.
- The goal in the roadmap, eight of ten trial PDFs with the right counts, is realistic.

## The tool

The trial is in `tool/pdf_trial`, outside the app. `bash run_all.sh` reads all PDFs in `test_files` in about 15 seconds. It uses `pdfium_dart` 0.4.5, which gives access to Google's PDFium directly. The app can use the same package.
