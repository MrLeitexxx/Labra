# The Labra project file

Version 1.0. A `.labra` file holds one chart that someone is stitching: the chart, what is done, and the file it came from.

The code is in [labra_project.dart](../packages/chart_files/lib/src/labra_project.dart).

## Contents

The file is a ZIP file. Text is JSON in UTF-8.

| File | Contents |
|---|---|
| `manifest.json` | What this is, and which version |
| `chart.json` | The chart. It only changes if you correct a stitch or replace a thread |
| `marks.json` | What is done, parked or a mistake, and since when |
| `history.json` | What can be undone and redone. Optional |
| `original` | The file that was imported, unchanged. Optional. Its real name is in the manifest |

Keeping the original means that a later version of Labra can read more from it.

## manifest.json

```json
{
  "format": "labra",
  "version": {"major": 1, "minor": 0},
  "id": "3f0c5a9e41d27b8860f1c2d3e4a5b697",
  "title": "Cottage",
  "original": "cottage.oxs",
  "revision": 12,
  "details": {"status": "paused", "countPerInch": 18, "strands": 1}
}
```

| Field | Meaning |
|---|---|
| `id` | 1 to 64 letters, digits, `-` or `_`. It stays the same for the life of the project |
| `title` | The user's name for the project. The chart has a title of its own |
| `original` | Left out if there is no original file |
| `revision` | Goes up by one each time the app writes the marks. It tells which journals belong to the file, see [Saving](#saving). Left out means 0 |
| `details` | What the user said about the project. Every field in it is optional, and a reader leaves out what it doesn't understand |

In `details`:

| Field | Meaning |
|---|---|
| `status` | `planned`, `active`, `paused` or `finished`. Left out if it follows from the marks |
| `countPerInch` | Stitches per inch on the user's fabric. Left out if it's as in the chart |
| `strands`, `lineStrands` | For crosses and for backstitch. Left out if they are as in the chart |

## chart.json

```json
{
  "title": "", "author": "", "copyright": "",
  "width": 2, "height": 2,
  "fabric": {"name": "Aida", "countPerInch": 14, "color": "#FFFFFF"},
  "palette": [
    {
      "color": "#C72B3B",
      "threads": [{"brand": "DMC", "code": "321", "name": "Red", "strands": 2}],
      "symbol": "M1 1L9 9"
    }
  ],
  "full": [[1, 1], [3, 0]],
  "parts": [[1, 0, "threeQuarter", "topLeft topRight bottomLeft", 1]],
  "lines": [[0, 0, 2, 2, "backstitch", 1]],
  "ornaments": [[1.5, 0.5, "knot", 1]]
}
```

Positions count from the top left corner of the chart. One unit is one square, so 0.5 is the middle of the first square. **Colours count from 1.** 0 means no stitch.

| Field | Meaning |
|---|---|
| `palette` | Each line of the thread list. The same thread can be there twice, for example with 1 and with 2 strands |
| `threads` | More than one for a blend. `strands` is left out if unknown |
| `symbol` | An SVG path in a square of 10 × 10. Left out if there is none |
| `lineColor`, `lineStrands` | For backstitch, if they differ. Optional |
| `original` | If the user replaced a thread: the `color`, `threads` and `lineColor` that the pattern has. Optional |
| `full` | Full stitches as `[how many, colour]`, square by square, row by row. Together they must fill the chart exactly |
| `parts` | `[column, row, kind, corners, colour]`. A square can have several. Kinds: `quarter`, `half`, `threeQuarter`, `petite`. Corners are those that the stitch covers |
| `lines` | `[x1, y1, x2, y2, kind, colour]`. Kinds: `backstitch`, and `straight` for one long stitch |
| `ornaments` | `[x, y, kind, colour, size in mm]`. Kinds: `knot`, `bead`, `button`, `sequin`. The size is optional |
| `unclear` | Optional. The squares, counted row by row from 0, that have two colours without the file saying if one of them is only a quarter stitch. The app lets the user choose for all of them |

The largest chart has 16,777,216 squares, and 1,048,576 stitches of the other kinds. A line counts once more for every square of its length.

## marks.json

```json
{"runs": [[1, 1, 1798200000], [3, 0, 0]]}
```

Each item is `[how many stitches, mark, when it last changed]`. The time is in seconds since 1 January 1970 UTC. 0 means unknown or never. Stitches after the last item were never marked.

| Mark | Meaning |
|---|---|
| 0 | Not done |
| 1 | Done |
| 2 | A mistake to unpick. Counts as not done |
| 3, 4, 5, 6 | A thread waits in the top left, top right, bottom left or bottom right corner. Not done. Only for full and part stitches |

A stitch has one mark at a time.

### The number of a stitch

Marks follow the number of each stitch, from 0:

1. **Squares**, row by row. A square without a full stitch has a number too. It can't be done or parked, but it can be a mistake.
2. **Part stitches**, by square. Those in the same square stay in the order of the file.
3. **Pieces of lines**, in the order of `lines`.
4. **Ornaments**, in the order of `ornaments`.

So two ¾ stitches in one square have different numbers, and each has its own mark.

### How a line is divided

You can mark a part of a long line, so lines are divided into pieces from start to end:

- A `straight` line is always one piece.
- If both the width and the height of a line are whole numbers of squares, it has as many pieces as their greatest common divisor, all equally long. A line of 6 × 4 squares has 2, and a line along the grid has one for each square.
- Any other line is divided where it crosses a corner of the grid. If it runs exactly along one direction, it's divided at every grid line that it crosses.

**These rules can't change in version 1.** If they did, marks would move to other stitches.

If the user corrects the chart, stitches get other numbers. The app writes the chart, the marks and the history with the new ones together.

## history.json

```json
{"undo": [[1, 1798200000, [[0, 1, 0, 0], [5, 2, 2, 1798100000]]]], "redo": []}
```

Each step is `[new mark, when, stitches]`, and the last step is the first to undo. The stitches are `[first number, how many, mark before, when that was set]`.

The app keeps the last 1,000 steps, or fewer if they have more than 200,000 stitches together. A reader that finds anything wrong here leaves out the history, and keeps the marks.

## Versions

- A reader accepts any file with the same major version. It must refuse a higher one, and say that a newer app is needed.
- A higher minor version only adds things. A reader keeps fields of the manifest and files in the ZIP that it doesn't know, and writes them back.
- Anything new inside `chart.json`, `marks.json` or `history.json` needs a new major version, because these are written again from what the app knows.

## Saving

To write a project file, the app writes `<name>.saving` next to it, reads that back to check it, and then puts it in place of the old one. If that fails, the old file is still there. See [safe_file.dart](../app/lib/saving/safe_file.dart).

### Projects in the app

That takes too long after every tap, so the app also keeps a journal. This is only about the app's own folder. Files that you save or send somewhere are always complete.

Each project has a folder with its ID as the name, see [project_store.dart](../app/lib/saving/project_store.dart):

| File | Contents |
|---|---|
| `project.labra` | The complete project, but not always with the latest changes |
| `journal.<revision>` | The changes since that revision of the project file |
| `copies/<date>.labra` | The project file as it was before the app first wrote it on that day. The last three are kept |
| `info.json`, `view.json` | The line in the list of projects, and what was on screen. The app can do without them |
| `picture.png` | A small picture of the finished pattern. The app makes it again if it's missing |
| `replaced.labra` | The project as it was before the user last took another copy of it instead. The app doesn't use it. It's there in case that was a mistake |
| `lock` | Prevents that two windows change the same project |

**The app adds a line to the journal before it goes on after a change.** If it stops at any moment, it does everything in the journal again the next time. Each line is a checksum (CRC-32 in 8 hexadecimal digits), a space, and one of these:

| Line | Meaning |
|---|---|
| `["mark", mark, when, [[first number, how many], ...]]` | These stitches changed |
| `["undo"]`, `["redo"]` | As it says |
| `["earlier", from, to]` | What was marked as done in this time was stitched earlier. Its time becomes 0. Both are in seconds since 1970, and `to` doesn't belong to it |

A last line that is damaged or incomplete doesn't count.

When the user leaves a project, the app writes the project file with the next revision, and only then deletes the journals before it. Until that is done, new changes go to the journal of the next revision, so both are read if the app stops in between.

A corrected chart doesn't go to a journal. The app writes the whole project file right away, and the journal starts again after that. If this fails, the old chart stays with its own journal, and the app tries again with the next change.

If the project file is damaged, the app takes the newest good copy, and tells the user.
