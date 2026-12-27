# Labra: feature list

Written 25 December 2026. When each part gets built is in [ROADMAP.md](ROADMAP.md).

The app opens a cross stitch chart, shows where to stitch, and remembers what is done. It works offline on Windows and Android.

**Release** says when a feature is planned: **1.0**, **1.1**, or **Later**.

Everything for 1.0 is in the app. What was only tested with a few files, or not on a real phone, is in the roadmap.

## 1. The three features that matter most

### 1.1 Backstitch on its own

| Feature | Release |
|---|---|
| Four views, one tap apart: everything, crosses only, backstitch only, and backstitch over faded crosses | 1.0 |
| Two more views for charts with beads: beads only, and beads over faded crosses. Each bead shows its symbol there | 1.0 |
| Marking follows the view. In a backstitch view you can't mark a cross by accident, and the other way round | 1.0 |
| Tap a line to mark all of it, or drag along it to mark only the part you've done | 1.0 |
| Highlight the backstitch of one colour | 1.0 |
| Show backstitch in a contrasting colour, for dark lines on dark crosses | 1.0 |
| Its own progress: lines done, length left, and thread needed | 1.0 |
| Blackwork, and patterns with only lines, work like any other | 1.0 |
| If a PDF has a separate backstitch chart, lay it over the crosses as one pattern | 1.0 |
| Draw backstitch yourself, snapping to the grid, for charts where the app can't read it | 1.0 |

### 1.2 Two three-quarter stitches in one square

Each stitch in a square is a separate thing, with its own colour, done mark, parking mark and undo. This covers two ¾ stitches, ¾ + ¼, two halves, four quarters, and a part stitch on top of a full one.

| Situation | What happens |
|---|---|
| A colour is highlighted | A tap or drag marks only that colour's stitch in the square. The other one never changes |
| No colour is highlighted | Tap the side of the square where the stitch is |
| The square is too small, or the tap could mean either stitch | The square opens enlarged, and you tap the stitch you mean |
| One of the two is done | Only its part of the square is filled in |
| Counting | Each stitch counts once, in its own colour. The thread list shows full, part and backstitches separately |

All of this is for 1.0.

**Some files are unclear.** An OXS file from most programs can say that a square has two colours, but not whether that means ¾ + ¾ or ¾ + ¼. Files from FlossCross and Bizzilla do say it. Many PDFs don't either. The app shows two stitches you can mark separately either way. A setting for each chart chooses between ¾ + ¾, ¾ for the darker colour, and ¾ for the lighter one. It starts at ¾ + ¾, and changing it keeps your marks.

### 1.3 Highlight a colour

| Feature | Release |
|---|---|
| Tap a colour in the thread list, or hold a stitch on the chart, to highlight every stitch of that colour | 1.0 |
| Choose how the rest looks: faded, grey or hidden, with a slider for the strength | 1.0 |
| Choose the highlight colour, so that white and pale threads stand out too | 1.0 |
| Highlight only what is left to stitch, or everything | 1.0 |
| The small overview map shows where the colour appears in the whole pattern | 1.0 |
| **Next** jumps to the nearest unfinished stitch of the colour | 1.0 |
| Count of what is left: in the whole pattern, and in the part on screen | 1.0 |
| Works for full, part and backstitches together | 1.0 |
| If a thread has several symbols, for example for one and for two strands, highlight one symbol or the whole thread | 1.0 |
| Several colours at once, each with its own highlight | 1.1 |

## 2. Files it opens

The app recognises a file by its contents, not only by its name. Other programs also use `.xsd` and `.pat` for unrelated files.

### Pattern files

| File | From | Release | Basis |
|---|---|---|---|
| `.bizzilla` | Bizzilla | 1.0 | Our own documented format, with French knots and beads since Bizzilla 1.4. Kinds that later versions add are only counted |
| `.oxs` | WinStitch, MacStitch, Cross Stitch Professional, FlossCross, KG-Chart and others | 1.0 | Published format |
| `.xsd` | Pattern Maker 4 | 1.0 | Open source readers, and real files from 4.8.4. Specialty stitches and curved lines are only counted |
| `.pat` | PCStitch 7 and 8 | 1.0 | Real files with their PDFs. Beads of version 8 are only counted |
| `.pat` | PCStitch 5 and 6 | 1.0 | An open source reader. Not tested with real files, and the app says so |
| `.fcjson` | FlossCross | 1.0 | Not published. Compared with the OXS and PDF of the same chart: every kind of stitch in it is the same. Kinds that weren't in it are counted |
| `.embproj` | Embroiderly | 1.1 | Open source |
| `.kxs` | KXStitch | 1.1 | Open source |
| `.xst` | Cstitch | Through Bizzilla | Open it in Bizzilla and save it as `.bizzilla`. The file holds the photo and steps, not the pattern |

### PDF and pictures

PDF matters most, because it is how most patterns are sold.

| Kind | Release | What to expect |
|---|---|---|
| PDF with symbols as text, such as those made for Pattern Keeper | 1.0 | Read automatically |
| PDF with symbols as drawings or small pictures | 1.0 | Symbols are matched by shape. You check the result |
| PDF with coloured squares and a thread list | 1.0 | Squares are matched to the list by colour. You check the result |
| Charts over several pages, with or without repeated rows | 1.0 | Joined into one chart. If that goes wrong, you show where each page belongs |
| Backstitch and part stitches in a PDF | 1.0 | Read where the PDF draws them as lines or small symbols. Otherwise you can add them by hand |
| Scanned pages, photos and screenshots of charts | 1.1 | You place a grid over the picture and mark squares. Highlighting a colour needs symbol recognition, which won't always work |
| PDF where the whole chart is one clear picture | 1.0 | You show the corners of the chart. The app counts the squares and reads their colours or symbols |
| PDF with a password | 1.0 | Opens if you type the password |

After every import, a check screen shows the size, the number of colours, the count for each thread compared with the PDF's own list, and anything that couldn't be read. **The app never leaves something out without saying so.**

### Files we can't promise

In a short search, I found no public description or open source reader for these pattern files. Crosstela says it opens `.chart`, `.xsp` and `.saga`, so it may be possible. Some files may be protected on purpose, and the app won't break protection.

| File | From | What to do instead |
|---|---|---|
| `.chart` | WinStitch, MacStitch | Export OXS from the program |
| `.xsp` | Cross Stitch Professional | Export OXS from the program |
| `.saga`, `.css` | Cross Stitch Saga | Ask the designer for the PDF, OXS, XSD or PAT |
| `.dize` | Cross Stitch Paradise | Use the PDF it was made from |
| `.hub`, `.cstx` | StitchHub, MyCozyApp | Export another format, if the app can |

If you open one of these, the app says this instead of only "can't open". If a maker publishes its format, it can move to the first table.

### Progress from other apps

| Source | Release |
|---|---|
| OXS with completed stitches marked | 1.0 |
| Pattern Keeper progress file (`.pk_progress`), together with the chart it belongs to | 1.1, needs a real file to test. One open source project has read one |
| Other trackers | Later, if their files can be read |

### Getting files in and out

| Feature | Release |
|---|---|
| Open from the file list, by sharing from another app, by dragging into the window, or by double-clicking | 1.0 |
| Keep the original file inside the project, so that a better import later doesn't lose your marks | 1.0 |
| Save the chart as OXS, with or without progress | 1.0 |
| Replace a chart with a corrected version from the designer, and keep the marks of every stitch that didn't change | 1.1 |

## 3. Seeing the chart

| Feature | Also in | Release |
|---|---|---|
| Symbols, colours, or both | Most trackers | 1.0 |
| Smooth zoom and movement over one joined chart, without page breaks | Pattern Keeper, Markup R-XP | 1.0 |
| Overview map | StitchHub | 1.0 |
| Grid with bold lines every 10 squares, row and column numbers, and centre marks | StitchHub | 1.0 |
| Thread number shown for the highlighted colour, so you needn't go back to the list | Pattern Keeper | 1.0 |
| Done stitches filled in with thread colour, faded, crossed out or hidden | Pattern Keeper, Cross Stitch Saga | 1.0 |
| Full, half, quarter, ¾ and backstitches, French knots and beads | Cross Stitch Saga | 1.0 |
| Turn each kind of stitch on or off | Cross Stitch Saga | 1.0 |
| Go to a row and column, and return to where you stopped | Markup R-XP | 1.0 |
| Highlight the current row and column | Aidaline | 1.0 |
| Turn or mirror the view | Cross Stitch Saga | 1.1 |
| Long, oblong and petite stitches, and other special stitches | Cross Stitch Saga | 1.1. Until then the app lists what it can't show |

## 4. Marking

| Feature | Also in | Release |
|---|---|---|
| Tap one stitch, or drag over many in any direction | Pattern Keeper | 1.0 |
| Mark a rectangle or a 10 × 10 block | Knytstudio | 1.0 |
| Mark all connected stitches of one colour | Aidaline | 1.0 |
| Mark a whole colour as done | MyCozyApp | 1.0 |
| Undo and redo, also after closing the app | MyCozyApp | 1.0 |
| One finger marks, two fingers move. Or a switch between moving and marking | – | 1.0 |
| Lock done stitches, so that a drag can't unmark them | Markup R-XP | 1.0 |
| Mark a mistake to unpick later | Pattern Keeper | 1.0 |
| Pen marks while fingers move the chart | StitchHub, MyCozyApp | 1.1 |
| Mark half of a cross, for people who first stitch all bottom legs | – | Later |

## 5. Parking

| Feature | Also in | Release |
|---|---|---|
| Park a thread in a square, with its corner | Pattern Keeper | 1.0 |
| Several parked threads in one square, one for each stitch | – | 1.0 |
| List of parked threads, and jump to each | MyCozyApp, Evenweave | 1.0 |
| Parking ends when you mark that stitch as done | Pattern Keeper | 1.0 |

## 6. Threads

| Feature | Also in | Release |
|---|---|---|
| List with symbol, colour, number, name, and stitches done and left | Pattern Keeper | 1.0 |
| Sort by number, by how much is left, or by almost finished | – | 1.0 |
| Estimate of skeins needed and left, for your fabric and number of strands | Cross Stitch Saga, Aidaline | 1.0 |
| DMC, including 01–35, and Anchor. Other brands keep the name and colour from the file | Most trackers | 1.0 |
| Blended threads shown as both threads | – | 1.0 |
| Replace a thread with another one, and remember the original | – | 1.0 |
| Threads you own, and a shopping list for a project | Evenweave, MyCozyApp | 1.1 |
| Suggested replacements between DMC and Anchor | – | 1.1 |

## 7. Progress

| Feature | Also in | Release |
|---|---|---|
| Stitches done today, in total, left, and percentage | Pattern Keeper | 1.0 |
| Progress for each colour and each kind of stitch | Pattern Keeper | 1.0 |
| Calendar with stitches for each day | Cross Stitch Saga | 1.0 |
| Expected finish date, from your recent pace | Markup R-XP | 1.0 |
| Daily goal and streak. Optional, off at first | Markup R-XP, Evenweave | 1.1 |
| Timer | Cross Stitch Saga | 1.1 |
| Notes and photos of your work by date | MyCozyApp | 1.1 |
| Picture or short film of the progress, to share | Knytstudio | Later |

## 8. Projects

| Feature | Also in | Release |
|---|---|---|
| All projects with picture, progress and last use | Most trackers | 1.0 |
| Status: planned, in progress, paused, finished | StitchHub | 1.0 |
| Saves by itself after every change | – | 1.0 |
| Save a project as one file, to keep or move to another device | Pattern Keeper, Evenweave | 1.0 |
| If a copy meets the same project with other marks: see how far both are, and choose one or keep both | – | 1.0 |
| Continue on another device: marks from both are combined, not overwritten | MyCozyApp, Knytstudio | 1.1 |

## 9. Comfort

| Feature | Release |
|---|---|
| Keep the screen on while stitching | 1.0 |
| Light and dark theme, also for the chart itself | 1.0 |
| Buttons reachable with one hand, on the left or right | 1.0 |
| Large text and screen reader labels | 1.0 |
| Colours that also work with colour blindness: marks never depend on colour alone | 1.0 |
| Keyboard shortcuts on Windows | 1.0 |
| English and Italian | 1.0 |
| Built-in help and a sample pattern to practise on | 1.0 |
| No account, no advertising, no tracking | 1.0 |

## 10. Not planned

- Designing patterns or turning photos into patterns. That is Bizzilla's job.
- Selling or sharing charts. They are usually copyrighted, so they stay on your devices and in your own backup.
- Online backup. To keep a project elsewhere or move it to another device, save it as a file.
- Competitions and social features.
- Breaking the protection of other apps' files.

## How this list was made

I read the websites or store pages of eight apps, six comparisons, and six open source projects on 25 December 2026. I haven't used the apps themselves.

- "Also in" names examples, not every app. It comes from the makers' own descriptions or from comparisons, some written by competitors.
- Of the seven store pages, only Markup R-XP describes a separate layer for marking backstitch. StitchHub can show lines as a separate layer if they come from a separate chart.
- **None of the store pages says how it handles two ¾ stitches in one square.** That doesn't prove that none can.
- Pattern Keeper's website says it doesn't support backstitch or part stitches yet. One comparison reports part stitches in its test version since late 2025.

### Sources

- Trackers: [Pattern Keeper](https://patternkeeper.app/) and its [FAQ](https://patternkeeper.app/faq/), [Markup R-XP](https://apps.apple.com/us/app/markup-r-xp/id1559524491), [Cross Stitch Saga](https://apps.apple.com/us/app/cross-stitch-saga/id1440279996), [StitchHub](https://apps.apple.com/us/app/stitchhub-cross-stitch/id1638915175), [MyCozyApp](https://apps.apple.com/app/id6739543638), [Evenweave](https://apps.apple.com/app/id6791623062), [Aidaline](https://apps.apple.com/app/id6845044117), [X-Stitch Tracker](https://apps.apple.com/app/id6766639867) (projects and threads only, no charts)
- Comparisons: [Crosstela](https://crosstela.com/library/apps/), [Knytstudio](https://www.knytstudio.com/blog/cross-stitch-progress-tracker-apps), [Stitchmate](https://stitchmate.app/compare), [Crosserly](https://crosserly.com/blog/best-cross-stitch-apps), [xstitch-patterns.net](https://xstitch-patterns.net/blog/cross-stitch-saga-guide/), [StitchThis](https://stitchthis.io/blog/cross-stitch-pattern-format-conversion)
- Formats: [OXS](https://www.ursasoftware.com/OXSFormat/), [notes on OXS and XSD](https://github.com/embroidery-space/xsp-specs) (MIT), [Embroiderly](https://github.com/embroidery-space/embroiderly) (GPL 3), [KXStitch](https://github.com/KDE/kxstitch) (GPL 2 or later), [StitchHaven](https://github.com/dannyelson82/stitchhaven) (GPL 3), [stitchx](https://github.com/Kate-nc/cross-stitch) (ISC), [a FlossCross reader](https://github.com/delucchi-cmu/fcjson-latex) (MIT)
