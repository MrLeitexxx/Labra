# Labra: roadmap

Written 25 December 2026. What the app does is in [FEATURES.md](FEATURES.md).

☐ not started · ◐ in progress · ☑ done

## 1. In brief

- **What:** an app to stitch from a chart and mark what is done, on Windows and Android, offline.
- **What makes it different:** backstitch on its own, every stitch in a square marked separately, and clear colour highlighting.
- **Opens:** PDF, OXS, Pattern Maker, PCStitch, FlossCross and Bizzilla files in version 1.0.
- **First usable version:** the end of phase 3, with Bizzilla and OXS files.

| Phase | Size | Result |
|---|---|---|
| ◐ 0. Foundations | S | An empty app that builds, and real files to test with |
| ☑ 1. Charts and PDF trial | M | The app understands Bizzilla and OXS files, and we know how well PDFs can be read |
| ◐ 2. Seeing the chart | L | Zoom, highlight a colour, backstitch on its own |
| ◐ 3. Marking | L | Mark, undo, park and save. **First usable version** |
| ◐ 4. More pattern files | M | Pattern Maker, PCStitch, FlossCross |
| ◐ 5. PDF | XL | Bought patterns open too |
| ☑ 6. Threads, progress, projects | M | Thread list, statistics, all projects in one place |
| ◐ 7. Project files | S | A project moves to another device as one file |
| ◐ 8. Completeness | M | Help, a sample pattern, accessibility |
| ◐ 9. Release | M | Version 0.9 to test, then version 1.0 |

Size is relative effort. Phase 5 is the largest and least certain.

## 2. A separate project

| Has its own | Detail |
|---|---|
| Folder | `C:\Projects\Labra`. Nothing in it refers to Bizzilla's folder |
| Git repository, website and releases | Separate from Bizzilla's |
| App ID, icon and release key | Both apps can be installed side by side |
| Project file | Holds the chart, the original file, your marks and the history |

**The only link is the published `.bizzilla` file format.** The tracker reads it like any other app's file, and never changes it.

Some of Bizzilla's code solves the same problems: reading `.bizzilla`, safe saving and the release script. We copy what is useful once, and then each project goes its own way. A fix in one doesn't reach the other by itself.

## 3. Technology

**Flutter**, as for Bizzilla. It draws large charts well on Windows and Android, and you already have the tools and experience. An iPhone version could come later from the same code, but needs a Mac and a paid Apple developer account.

| Need | Choice |
|---|---|
| Reading PDFs | `pdfium_dart`, which is Google's PDFium. MIT licence, supports Windows and Android, last updated 25 December 2026. The [trial](PDF_TRIAL.md) showed that it gives us enough detail |
| Everything else | The packages that worked in Bizzilla |

```
Labra/
├─ app/                 Screens, touch, dialogs
├─ packages/
│  ├─ chart/            Chart, stitches, marks, counting. No screen code
│  ├─ chart_files/      One reader for each file type
│  └─ chart_pdf/        Charts from PDFs
├─ docs/
└─ test_files/          Patterns to test with. Git ignores them
```

### The most important design choice

**Every stitch is a separate item, and a square can hold several.** Marks belong to stitches, not squares.

Bizzilla can't be the model here. It stores one colour for each corner of a square, and two ¾ stitches together need six corners. Changing this after people have saved progress would be hard, so it comes first.

| Part of a chart | Stored as |
|---|---|
| Full stitches | One number for each square, which stays fast for very large charts |
| Part stitches | A list for each square that has any: kind, corners, colour |
| Backstitch | Lines, divided where they cross a corner of the grid, so that part of a long line can be done |
| Knots, beads and others | A list with position, kind and colour |

Each mark also stores when it last changed. That gives the calendar, and later lets two devices combine their marks.

## 4. Phases

### Phase 0: foundations

- ☑ Name, folder, Git, licence, app ID and icon. The two packages are added in phase 1, with their first code
- ☑ An empty app in English and Italian, with tests
- ☑ First test files
- ☑ It builds for Windows and Android
- ☑ It starts on your PC, and on an Android emulator
- ☐ It starts on your phone

**Finished when** the app starts on your PC and phone.

### Phase 1: charts and PDF trial

- ☑ The chart described above, with counting and tests
- ☑ Readers for `.bizzilla` and OXS, including completed stitches in OXS
- ☑ The tracker's own project file, with safe saving. The format is written down in [LABRA_FORMAT.md](LABRA_FORMAT.md)
- ☑ A trial with 13 PDFs: which symbols, lines and thread lists can we read? The answer is in [PDF_TRIAL.md](PDF_TRIAL.md)

**Finished when** a large pattern opens with the same count for all 294 threads, a test chart with two ¾ stitches in a square keeps them apart after saving, and a short report says what to expect from PDFs.

### Phase 2: seeing the chart

- ☑ Opening Bizzilla, OXS and Labra files, with a plain explanation for files that can't be opened yet
- ☑ Symbols and colours, zoom, grid, numbers and overview map
- ☑ Highlight a colour, in all the ways listed in the features
- ☑ The four backstitch views
- ☑ Part stitches drawn separately in their square
- ☑ Going to a row and column, and to the next stitch of a colour
- ☑ Moves smoothly on a PC, see below
- ☐ Moves smoothly on your phone

**Finished when** a chart of 1,000 × 1,000 stitches moves smoothly on your phone, and you can find every stitch of a pale colour without searching.

The speed was measured on a laptop with Intel UHD 620 graphics, with a made-up chart of 1,000 × 1,000 squares, 200 colours, 50,166 part stitches, 15,050 steps of backstitch and 2,000 knots. A screen shows 60 pictures a second, which leaves 16 ms for each. Preparing and drawing happen at the same time, so each has 16 ms.

| | Preparing (ms) | Drawing (ms) |
|---|---|---|
| Moving, far away | 0.7 | 4.1 |
| Moving, half way, with all backstitch drawn in full | 2.1 | 12.4 |
| Moving, smallest readable symbols | 2.2 | 12.3 |
| Moving, close up | 0.9 | 5.7 |
| Zooming in and out | 0.8 | 7.0 |
| A colour highlighted, whole chart on screen | 0.5 | 4.2 |

These are the middle values. Half way, about one picture in ten takes slightly longer than 16 ms. A few single ones take up to 44 ms, for example right after the look changes.

### Phase 3: marking

- ☑ Tap, drag, rectangle, connected stitches and whole colour
- ☑ Separate marking for stitches that share a square, and for backstitch
- ☑ Undo, lock, parking and mistakes to unpick
- ☑ Saves by itself after every change. A test stops the app 20 times at random moments, and checks that nothing is lost
- ☑ A simple list of projects, to go on where you stopped. Pictures and more come in phase 6
- ☐ You've stitched from it for a few evenings

**Finished when** you've stitched from it for a few evenings, and closing the app at any moment loses nothing. **First usable version.**

The speed of marking, measured on the same laptop and with the same chart as in phase 2:

| | Time (ms) |
|---|---|
| One tap, including saving it | 0.3 |
| Drawing over stitches with a finger, for each picture | 4 to 11 |
| Marking all 1,000,000 squares and everything else at once | 471 |
| Writing the whole project file, in the background | 394 |

### Phase 4: more pattern files

- ☑ Pattern Maker 4, and PCStitch 7 and 8. Version 8 was planned for later, but most files found online have it
- ◐ PCStitch 5 and 6. They follow KXStitch's source, but no real file was found to test with, so the app says so
- ☑ FlossCross: full, half, ¾, ¼, petite and two-colour stitches, and backstitch. A half stitch in the other direction (`\`) wasn't in the test file, so it is only counted
- ☑ The check screen after import, with a list of what couldn't be read
- ☑ Clear messages for files we can't read, with what to do instead
- ☑ A real file from FlossCross with every kind of stitch
- ☑ The same chart from FlossCross as OXS and PDF. It showed which corner or diagonal each kind means, and where the backstitch goes
- ☑ Beads apart from knots, with two views of their own
- ☑ French knots and beads from `.bizzilla` files, which Bizzilla writes since version 1.4
- ☐ A real PCStitch 8 file with beads, with its PDF. Until then, these files open without their beads, and the app says how many are missing

**Finished when** real files of each type match the program's own thread counts, and damaged files give a message instead of a crash.

What was compared:

| | Result |
|---|---|
| Pattern Maker, a chart with blends | Every thread count and the length of the backstitch match its PDF |
| Pattern Maker, Piggies | All squares are the same as in its OXS file |
| PCStitch, 271 free files | All open without problems: 36 of version 7, and 235 of version 8 |
| PCStitch, 33 of them with a one-page PDF | 30 match in every symbol. In the other 3, the PDF prints some symbols more than once |
| FlossCross, a chart with every kind of stitch | Every stitch is the same from `.fcjson` and OXS, and the PDF has its symbols in the same corners |
| Damaged files, about 143,000 | Real files, cut off or changed at random. All give a chart or a message, none a crash |

Not read yet: specialty stitches and curved lines of Pattern Maker, which the check screen counts, and the beads of PCStitch 8, which it counts too.

### Phase 5: PDF

- ☑ PDFs with symbols as text
- ☑ Several pages joined, with repeated rows removed, also if they are printed sideways or count from the middle
- ☑ Thread lists in different layouts, also blends, and lists that show the symbols in another font or size
- ☑ Symbols as drawings or pictures, and coloured squares
- ☑ Backstitch, part stitches, half stitches and French knots. A separate backstitch chart is laid over the crosses
- ☑ PDFs with a password
- ☑ The check screen compares each thread with the count that the PDF prints, marks every doubt, and lets you correct threads and kinds of stitch
- ☑ A guided import for anything the app can't find: show the pages and corners of the chart. It counts the squares, and you can correct the numbers and the order of the pages
- ☐ You've opened some of your own PDFs

**Finished when** at least eight of the ten trial PDFs open with the right counts, and the other two can be opened with the guided import.

What was compared:

| | Result |
|---|---|
| The 13 PDFs of the [trial](PDF_TRIAL.md) | 12 open by themselves. The other one, chart I, is one picture, and opens with the guided import: 100 × 80 squares and its ten colours |
| Charts that also exist as a chart file, 50 PDFs | In 49, every full stitch is at the right place with the right thread. The other one is Piggies in black and white, where the PDF itself has no symbol for 160 squares. The app says which thread is missing |
| Their part stitches, 19 PDFs | Right in 18. In FlossCross's test chart, 96 of 471 are different, because petite stitches in two colours look the same as a ¾ and a ¼ |
| Their backstitch, 25 PDFs | Complete in 19. In five others, 1 to 8 steps are missing or a little off, of 548 to 2,204. In the last one, 68 of 652 are missing, and specialty stitches are read as backstitch |
| Symbols | Compared with the PDF by eye. Nearly all are clean, also where backstitch runs through them. One of the practice files still has small numbers next to its symbols, and a magazine chart has a few bits of text among them |
| PDFs that Bizzilla 1.5 makes, 35 of 8 patterns, compared with the project | Every full stitch, line, knot and bead is right, in all three colour styles and with 30 to 120 squares across a page. A ¾ with a ¼ stitch looks like two ¾ there, and the app says so. Some of them are tests that also run on GitHub |
| Damaged PDFs | One made-up PDF, cut off or changed in 60 ways. All give a chart or a message |

Largest so far: 480 × 270 squares with 294 threads, on 80 pages.

What a PDF often doesn't say, so that the app asks or tells you: whether a small symbol is a ¾ or a ¼ stitch, in which direction half stitches go, and which thread a line has if the list doesn't show it.

Still hard: lists with a second kind of thread for the same symbol, such as metallic thread or pearl cotton. Some of their threads stay open, and you choose them on the check screen.

### Phase 6: threads, progress and projects

- ☑ Thread list that you can sort, with an estimate of skeins for your fabric and strands
- ☑ Replacing a thread everywhere, also in blends, and going back to what the pattern says
- ☑ A complete DMC list, with the newer colours 01–35, and lists of Anchor and Madeira. Done in phase 5, because PDFs need them. Since 27 December 2026 also Cosmo, and better colours, mainly for Anchor
- ☑ Adding and correcting single stitches, for charts that the app can't read completely: crosses, ¾, ½ and ¼ stitches, backstitch, French knots and beads. The marks of all other stitches stay
- ☑ Today, total, by kind of stitch, calendar and expected finish date. If you marked something later than you stitched it, you can say so
- ☑ Projects with picture, status and progress

**Finished when** the thread list tells you what to buy for a new project.

How the estimate works: a cross takes 10 times the side of a square for each strand, with the ends and the way to the next one. With two strands on Aida 14, a skein of 8 metres is enough for 1,323 crosses. One stitched trial got 1,650 to 1,850, and a careful table for planning says 1,050 to 1,200, so this is in between. Two of the test patterns print the number of skeins, for 36 and for 7 threads. The estimate is the same for all of them, but it was always one skein, so a pattern with larger areas would be a better test.

Not there yet: petite stitches, sequins and buttons can't be added by hand, only removed.

### Phase 7: project files

- ☑ Save and open a project as one file, with every mark and what can be undone
- ☑ If the project is on the device already, with other marks, the app shows how far both copies are, and asks which one to keep, or both

**Finished when** a project from your phone opens on your PC with every mark.

Tests do this. It still has to be tried with a real phone and PC.

### Phase 8: completeness

- ☑ Built-in help in 13 short topics, and one more with the keyboard shortcuts on Windows. All texts are in English and Italian
- ☑ A sample pattern to practise on: a luzzu, a fishing boat from Malta, with every kind of stitch that Labra can mark
- ☑ Opening a chart by sharing it to Labra on Android, by dropping it on the window, or by starting the app with it. If a chart is open already, it's saved and closed first
- ☑ Saving a chart as OXS, with or without what is done. Bizzilla opens these files with the same stitches
- ☑ Dark fabric for the evening, and buttons on the left or on the right
- ☑ Keyboard shortcuts for every tool. You can choose and mark squares without a mouse
- ☑ With a screen reader, you go to a square by its column and row, and mark each stitch in it with a button
- ☑ For squares with two colours that a file leaves open: ¾ and ¾, or ¾ and ¼, for the whole chart
- ☑ How much backstitch is left, and how much thread it takes
- ☑ Every 1.0 line in the feature list compared with the app
- ☐ Someone who uses a screen reader has tried it
- ☐ A native speaker has read the Italian texts

**Finished when** every 1.0 line in the feature list is in the app.

Double-clicking a Labra project works with the installer of phase 9.

Tests check on every screen, in light and dark, that each button has a name and is large enough for a finger, and that texts stand out from what is behind them. On a phone, the rows with six views and eight tools have buttons that are 40 instead of 48 pixels wide, because no more fits.

What OXS can't keep: parked threads, mistakes, days, symbols, and sizes of beads that aren't whole millimetres. All other stitches of the test files come back the same.

### Phase 9: release

Versions 0.9 are for a few testers. What they find is fixed before 1.0.

- ☑ An installer for Windows and an APK for Android, made by one script
- ☑ A double-click opens Labra's projects. Charts of other programs keep opening as before, and Labra is one more choice under "Open with"
- ☑ "About Labra" shows the version and all licences, with links to the website, the privacy policy, the source code and a place to report problems
- ☑ [A page for testers](TESTING.md)
- ☑ Version 0.9.0 is on GitHub, and the website has the downloads
- ☑ Version 0.9.1, which reads PDFs of Bizzilla 1.5 completely, is on GitHub and the website
- ☐ A few stitchers have tried it with their own patterns
- ☐ The app is registered for Android's developer verification, which Google plans for all apps in 2027
- ☐ Version 1.0.0

[How to make a release](RELEASE.md) lists everything that has to be done before 1.0.

### After 1.0

| Version | Contents |
|---|---|
| **1.1** | Combine marks from two devices · Scans and photos of charts · Pattern Keeper progress · Threads you own and shopping list · Timer, goals and journal · Corrected charts without losing marks · More file types |
| **Later** | iPhone, Mac or Linux · Marking half crosses · Progress films · More languages |

## 5. Risks

| Risk | What we do |
|---|---|
| Every designer's PDF is different | Trial in phase 1, before anything depends on it. Guided import for the rest |
| Wrong stitches after an import, noticed weeks later | Compare counts with the pattern's own list, and show every doubt before stitching starts |
| Pattern Maker and PCStitch versions differ | Accept only what tests confirm. Refuse the rest with advice, never guess |
| Symbols differ from the printed chart. Pattern Maker and PCStitch use their own symbol fonts | Use the file's symbol where possible. Otherwise say so, and let the user choose symbols |
| Lost progress | Save after every change, keep earlier copies, and test by stopping the app at random |
| Large charts are slow on phones | Speed test in phase 2, on your real phone |
| Other programs may not open an OXS file with half-finished squares, because OXS has one "done" mark for two colours | The full progress is always in our own file. Tested with Bizzilla so far |
| Test patterns are copyrighted | They stay in a folder that Git ignores |
| 1.0 grows too large | New ideas go to 1.1 unless they belong to the three main features |

## 6. Decisions

| Decision | Status |
|---|---|
| Name | **Labra**, Maltese for needle. A quick search on 25 December 2026 found no app or software trademark with this name. Google Play has a developer called LABRA. Search the trademark registers before release |
| App ID | `com.leitex.labra` |
| Licence | **GPL 3 or later**, the same as Bizzilla. We can reuse Bizzilla's code and learn from the open source readers |
| iPhone | Not in 1.0 |
| Online backup | Not planned. A backup to Google Drive was built on 26 December 2026 and removed on the same day, before any release. The app doesn't use the internet |
