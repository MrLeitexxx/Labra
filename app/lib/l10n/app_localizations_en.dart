// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get tagline => 'Stitch from your chart, and mark what is done';

  @override
  String get earlyVersion =>
      'This is an early version. It opens charts from Bizzilla, Pattern Maker, PCStitch and FlossCross, OXS files and PDF charts.';

  @override
  String get about => 'About Labra';

  @override
  String get aboutText =>
      'Labra is Maltese for needle. The app is free software, under the GNU General Public License, version 3 or later. It comes without any warranty.';

  @override
  String get openChart => 'Open a chart';

  @override
  String get opening => 'Opening the chart…';

  @override
  String get ok => 'OK';

  @override
  String get cancel => 'Cancel';

  @override
  String get close => 'Close';

  @override
  String get cantOpen => 'This file can’t be opened';

  @override
  String get damagedFile =>
      'It isn’t a chart that Labra knows, or it’s damaged.';

  @override
  String unknownVersion(String program) {
    return 'This is a file from $program, in a version that Labra doesn’t know. Reading it anyway could give wrong stitches. If you have $program, try to save the chart as another version. If the pattern also came as an OXS file, open that one.';
  }

  @override
  String damagedFrom(String program) {
    return 'This is a file from $program, but it’s damaged, or made in a way that Labra doesn’t know. Copy or download it again. If you have $program, open it there and save it anew.';
  }

  @override
  String get newerFile =>
      'It was made by a newer version of the program. Update Labra and try again.';

  @override
  String notYet(String program) {
    return 'This is a file from $program. Labra will open these in a later version.';
  }

  @override
  String notYetOxs(String program) {
    return 'This is a file from $program. Labra will open these in a later version. Until then, save the chart as OXS in that program, and open that file here.';
  }

  @override
  String useOxs(String program) {
    return 'This is a file from $program, and nobody has published how to read it. Save the chart as OXS in that program, and open that file here.';
  }

  @override
  String get cstitchFile =>
      'This is a Cstitch project. It holds the photo and the steps, but not the finished chart. Open it in Bizzilla and save it there.';

  @override
  String get pictureFile => 'This is a picture. Labra needs a chart file.';

  @override
  String get chooseChart => 'Which chart?';

  @override
  String chartNumber(int number) {
    return 'Chart $number';
  }

  @override
  String get checkChart => 'Check the chart';

  @override
  String chartSize(int width, int height) {
    return '$width × $height squares';
  }

  @override
  String get noStitches => 'No stitches';

  @override
  String get leftOut => 'Labra left something out';

  @override
  String get goodToKnow => 'Good to know';

  @override
  String get nothingLeftOut =>
      'Labra found nothing in this file that it can’t show.';

  @override
  String get compareCounts =>
      'If your pattern has a thread list with numbers, compare them with these.';

  @override
  String get startStitching => 'Start stitching';

  @override
  String problemUnknownStitch(int count, String countText, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countText stitches of a kind that Labra can’t show ($name)',
      one: '$countText stitch of a kind that Labra can’t show ($name)',
    );
    return '$_temp0';
  }

  @override
  String problemOutside(int count, String countText) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countText stitches outside the chart',
      one: '$countText stitch outside the chart',
    );
    return '$_temp0';
  }

  @override
  String problemUnknownColor(int count, String countText) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countText stitches without a known colour',
      one: '$countText stitch without a known colour',
    );
    return '$_temp0';
  }

  @override
  String problemTwice(int count, String countText) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$countText squares with two full stitches. Labra shows the last one',
      one: '$countText square with two full stitches. Labra shows the last one',
    );
    return '$_temp0';
  }

  @override
  String problemUnclear(int count, String countText) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$countText squares with two colours. The file doesn’t say if these are two ¾ stitches, or a ¾ and a ¼. Labra shows two ¾',
      one:
          '$countText square with two colours. The file doesn’t say if these are two ¾ stitches, or a ¾ and a ¼. Labra shows two ¾',
    );
    return '$_temp0';
  }

  @override
  String get problemOther =>
      'Texts or pictures in the file that Labra doesn’t show';

  @override
  String get specialStitches => 'specialty stitches';

  @override
  String get curvedLines => 'curved lines';

  @override
  String problemUntested(String program) {
    return 'Labra hasn’t been tested with real files from $program. Compare the chart with the original before you start.';
  }

  @override
  String problemUntestedOxs(String program) {
    return 'Labra hasn’t been tested enough with files from $program. Compare the chart with the original before you start. If something is wrong, save it as OXS there, and open that file here.';
  }

  @override
  String get ownSymbols =>
      'Labra can’t use the symbols of this file, so it chose its own. They may differ from your printed chart.';

  @override
  String someOwnSymbols(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Labra found no symbol for $count colours, so it chose some.',
      one: 'Labra found no symbol for $count colour, so it chose one.',
    );
    return '$_temp0 Your printed chart may look different there.';
  }

  @override
  String get readingPdf => 'Reading the PDF…';

  @override
  String get readingPdfLong => 'This can take a while for a large pattern.';

  @override
  String get damagedPdf =>
      'This PDF is damaged, or made in a way that Labra can’t read. Copy or download it again.';

  @override
  String get pdfPassword => 'This PDF has a password';

  @override
  String get password => 'Password';

  @override
  String get wrongPassword => 'This isn’t the right password.';

  @override
  String get showPassword => 'Show the password';

  @override
  String get hidePassword => 'Hide the password';

  @override
  String get open => 'Open';

  @override
  String get noChartFound => 'No chart found';

  @override
  String get noChartFoundText =>
      'Labra found no chart in this PDF by itself. If there is one, you can show Labra where it is. This works with clear pictures, but not yet with scans or photos of paper.';

  @override
  String get showChart => 'Show the chart';

  @override
  String get showChartHint =>
      'Move the corners to the outer edge of the squares, without the numbers around them.';

  @override
  String get chartOnPage => 'A part of the chart is on this page';

  @override
  String get squaresAcross => 'Columns';

  @override
  String get squaresDown => 'Rows';

  @override
  String get firstColumn => 'First column';

  @override
  String get firstRow => 'First row';

  @override
  String get firstSquareHint =>
      'If the chart goes over several pages, show it on each one. The first column and row say where a page belongs: after a page with columns 1 to 60, the next one starts at column 61.';

  @override
  String get cantCountSquares =>
      'Labra can’t count the squares here. Move the corners, or type the numbers.';

  @override
  String get readChart => 'Read the chart';

  @override
  String get noStitchesThere =>
      'Labra found no stitches there. Check the corners and the numbers.';

  @override
  String pageNumber(int page, int all) {
    return 'Page $page of $all';
  }

  @override
  String get previousPage => 'Previous page';

  @override
  String get nextPage => 'Next page';

  @override
  String get seePdf => 'See the PDF';

  @override
  String get chartWrong => 'The chart isn’t right';

  @override
  String get checkThis => 'Please check this';

  @override
  String get pdfNote =>
      'A PDF only says what is drawn where. Labra worked out the rest, so compare a few places with your pattern before you start. You can correct single stitches later.';

  @override
  String get tapToCorrect => 'Tap a line to correct it.';

  @override
  String symbolsWithoutThread(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count symbols or colours have no thread yet. Tap them below to choose',
      one:
          '$count symbol or colour has no thread yet. Tap it below to choose one',
    );
    return '$_temp0';
  }

  @override
  String linesWithoutThread(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count kinds of backstitch have no thread yet. Tap them below to choose',
      one:
          '$count kind of backstitch has no thread yet. Tap it below to choose one',
    );
    return '$_temp0';
  }

  @override
  String threadsNotOnChart(String names) {
    return 'In the PDF’s thread list, but not found on the chart: $names. Stitches may be missing';
  }

  @override
  String problemUnclearSquare(int count, String countText) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$countText squares that can be read in two ways. Labra shows one of them',
      one:
          '$countText square that can be read in two ways. Labra shows one of them',
    );
    return '$_temp0';
  }

  @override
  String guessedThreads(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count threads were chosen only by their colour. They’re marked below',
      one: '$count thread was chosen only by its colour. It’s marked below',
    );
    return '$_temp0';
  }

  @override
  String countsMatch(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'All $count numbers of stitches in the PDF’s thread list are the same as here.',
      one: 'The number of stitches in the PDF’s thread list is the same as here.',
    );
    return '$_temp0';
  }

  @override
  String countsDiffer(int count, int all) {
    return '$count of $all numbers of stitches in the PDF’s thread list are different here. They’re marked below';
  }

  @override
  String listSays(String number) {
    return 'The PDF’s list says $number';
  }

  @override
  String get chosenByColor => 'Chosen by its colour. Please check';

  @override
  String get noThreadYet => 'No thread yet';

  @override
  String get halvesNote =>
      'The PDF doesn’t say which way the ½ stitches go. Labra shows them all like this: /';

  @override
  String cornerQuestion(int count, String countText) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$countText symbols are in only one corner of a square. Are these ¾ or ¼ stitches?',
      one:
          '$countText symbol is in only one corner of a square. Is that a ¾ or a ¼ stitch?',
    );
    return '$_temp0';
  }

  @override
  String get chooseThread => 'Choose the thread';

  @override
  String get whatIsIt => 'What is it?';

  @override
  String get crossOrPart => 'Cross or part stitch';

  @override
  String get notAStitch => 'Not a stitch';

  @override
  String get inPdfList => 'In the PDF’s thread list';

  @override
  String get similarThreads => 'Most like its colour';

  @override
  String get allThreads => 'Threads of DMC, Anchor and Madeira';

  @override
  String useAsTyped(String text) {
    return 'Use “$text”';
  }

  @override
  String chartLabel(int width, int height) {
    return 'Chart, $width by $height squares';
  }

  @override
  String get overview => 'Overview';

  @override
  String get threads => 'Threads';

  @override
  String threadCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count colours',
      one: '$count colour',
    );
    return '$_temp0';
  }

  @override
  String get findThread => 'Find a number or name';

  @override
  String get noThreadFound => 'No thread has this number or name.';

  @override
  String unnamedColor(int number) {
    return 'Colour $number';
  }

  @override
  String strands(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count strands',
      one: '$count strand',
    );
    return '$_temp0';
  }

  @override
  String get fullStitches => 'full';

  @override
  String get partStitches => 'part';

  @override
  String get backstitches => 'backstitch';

  @override
  String get knotStitches => 'knots';

  @override
  String get beadStitches => 'beads';

  @override
  String backstitchLength(String length) {
    return '$length squares of backstitch';
  }

  @override
  String get allDone => 'all done';

  @override
  String get layerEverything => 'Everything';

  @override
  String get layerCrosses => 'Crosses only';

  @override
  String get layerLines => 'Backstitch only';

  @override
  String get layerLinesOver => 'Backstitch over faded crosses';

  @override
  String get layerBeads => 'Beads only';

  @override
  String get layerBeadsOver => 'Beads over faded crosses';

  @override
  String get view => 'View';

  @override
  String get squares => 'Squares';

  @override
  String get colorsAndSymbols => 'Colours and symbols';

  @override
  String get symbolsOnly => 'Symbols';

  @override
  String get colorsOnly => 'Colours';

  @override
  String get highlighting => 'Highlighting';

  @override
  String get highlightColor => 'Highlight colour';

  @override
  String highlightColorNumber(int number) {
    return 'Highlight colour $number';
  }

  @override
  String get otherStitches => 'Other stitches';

  @override
  String get restFaded => 'Faded';

  @override
  String get restGray => 'Grey';

  @override
  String get restHidden => 'Hidden';

  @override
  String get fading => 'How faded';

  @override
  String get onlyLeft => 'Highlight only what is left to stitch';

  @override
  String get backstitchColors => 'Backstitch colours';

  @override
  String get linesThread => 'Thread';

  @override
  String get linesFile => 'From the file';

  @override
  String get linesBright => 'Bright';

  @override
  String get alsoShow => 'Also show';

  @override
  String get showParts => 'Part stitches';

  @override
  String get showOrnaments => 'Knots and beads';

  @override
  String get showCenter => 'Centre lines';

  @override
  String get highlight => 'Highlight';

  @override
  String get stopHighlighting => 'Stop highlighting';

  @override
  String highlightedLeft(String all, String here) {
    return '$all left · $here on screen';
  }

  @override
  String highlightedAll(String all, String here) {
    return '$all in the chart · $here on screen';
  }

  @override
  String get notInView => 'Nothing to highlight in this view';

  @override
  String get next => 'Next';

  @override
  String get nextHint =>
      'Go to the nearest stitch of this colour that isn’t on screen';

  @override
  String get allOnScreen => 'All stitches of this colour are on screen.';

  @override
  String get wholeThread => 'All symbols of this thread';

  @override
  String place(int column, int row) {
    return 'Column $column, row $row';
  }

  @override
  String get emptySquare => 'Nothing to stitch here';

  @override
  String get stitchFull => 'Full stitch';

  @override
  String get stitchHalf => 'Half stitch';

  @override
  String get stitchQuarter => '¼ stitch';

  @override
  String get stitchThreeQuarter => '¾ stitch';

  @override
  String get stitchPetite => 'Petite stitch';

  @override
  String get stitchBack => 'Backstitch';

  @override
  String get stitchStraight => 'Straight stitch';

  @override
  String get stitchKnot => 'French knot';

  @override
  String get stitchBead => 'Bead';

  @override
  String get stitchSequin => 'Sequin';

  @override
  String get stitchButton => 'Button';

  @override
  String get goTo => 'Go to a square';

  @override
  String get column => 'Column';

  @override
  String get row => 'Row';

  @override
  String get go => 'Go';

  @override
  String outOfRange(int last) {
    return '1 to $last';
  }

  @override
  String get showAll => 'Show the whole chart';

  @override
  String get zoomIn => 'Zoom in';

  @override
  String get zoomOut => 'Zoom out';

  @override
  String get toolMove => 'Move';

  @override
  String get toolMark => 'Mark stitches';

  @override
  String get toolMarkLocked => 'Mark stitches. Done ones are protected';

  @override
  String get toolArea => 'Rectangle or 10 × 10 block';

  @override
  String get toolConnected => 'Connected stitches';

  @override
  String get toolPark => 'Park a thread';

  @override
  String get toolMistake => 'Mistake to unpick';

  @override
  String get moreTools => 'More tools';

  @override
  String get protectDone => 'Protect done stitches';

  @override
  String get undo => 'Undo';

  @override
  String get redo => 'Redo';

  @override
  String get nothingChosen => 'Nothing to mark here';

  @override
  String stitchCount(int count, String countText) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countText stitches',
      one: '$countText stitch',
    );
    return '$_temp0';
  }

  @override
  String doneOf(String count) {
    return '$count done';
  }

  @override
  String get crosses => 'Crosses';

  @override
  String get knots => 'French knots';

  @override
  String get beads => 'Beads';

  @override
  String get markDone => 'Mark as done';

  @override
  String get markLeft => 'Not done';

  @override
  String get whichStitch => 'Which stitch?';

  @override
  String get whichCorner => 'Where does the thread wait?';

  @override
  String get places => 'Parked threads and mistakes';

  @override
  String get parkedThreads => 'Parked threads';

  @override
  String get noParked =>
      'Choose “Park a thread”, and tap the square where it waits, near that corner. Marking the stitch as done ends the parking.';

  @override
  String get mistakes => 'Mistakes to unpick';

  @override
  String get noMistakes =>
      'Choose “Mistake to unpick”, and tap what is wrong. This also works in an empty square.';

  @override
  String get bareSquare => 'Empty square';

  @override
  String get removeParked => 'No longer parked';

  @override
  String get removeMistake => 'Unpicked';

  @override
  String get stateDone => 'Done';

  @override
  String get stateMistake => 'To unpick';

  @override
  String stateParked(String corner) {
    return 'Parked at the $corner';
  }

  @override
  String get cornerTopLeft => 'top left';

  @override
  String get cornerTopRight => 'top right';

  @override
  String get cornerBottomLeft => 'bottom left';

  @override
  String get cornerBottomRight => 'bottom right';

  @override
  String get doneStitches => 'Done stitches';

  @override
  String get doneFaded => 'Pale';

  @override
  String get doneFilled => 'Thread colour';

  @override
  String get doneCrossed => 'Crossed out';

  @override
  String get doneHidden => 'Hidden';

  @override
  String get moreForColor => 'More for this colour';

  @override
  String get markAllDone => 'Mark all as done';

  @override
  String get markAllLeft => 'Mark all as not done';

  @override
  String markAllDoneQuestion(int count, String countText, String thread) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Mark $countText stitches of $thread as done?',
      one: 'Mark $countText stitch of $thread as done?',
    );
    return '$_temp0';
  }

  @override
  String markAllLeftQuestion(int count, String countText, String thread) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Mark $countText stitches of $thread as not done?',
      one: 'Mark $countText stitch of $thread as not done?',
    );
    return '$_temp0';
  }

  @override
  String get markAllText =>
      'This is for the whole chart, not only for what is on screen. You can undo it.';

  @override
  String get nothingToMark => 'There is nothing to change.';

  @override
  String get doneLocked => 'Done stitches are protected.';

  @override
  String get allowChanges => 'Stop protecting';

  @override
  String get alreadyDone => 'This stitch is already done.';

  @override
  String get onlyCrosses =>
      'Threads can only be parked in squares with a stitch.';

  @override
  String progress(String percent, String left) {
    return '$percent done · $left left';
  }

  @override
  String get notSaved =>
      'Your last marks couldn’t be saved. The device may be full. Make some room, and try again.';

  @override
  String get tryAgain => 'Try again';

  @override
  String get yourProjects => 'Your projects';

  @override
  String percentDone(String percent) {
    return '$percent done';
  }

  @override
  String lastOpened(String date) {
    return 'last opened $date';
  }

  @override
  String options(String title) {
    return 'Options for $title';
  }

  @override
  String get rename => 'Change the name';

  @override
  String get projectName => 'Name';

  @override
  String get save => 'Save';

  @override
  String get saveCopy => 'Save a copy';

  @override
  String get copySaved => 'The copy is saved, with all your marks.';

  @override
  String get copyFailed => 'The copy couldn’t be saved.';

  @override
  String get delete => 'Delete';

  @override
  String deleteQuestion(String title) {
    return 'Delete “$title”?';
  }

  @override
  String deleteText(String percent) {
    return 'This also deletes your marks: $percent is done. You can’t undo it. To keep them, save a copy first.';
  }

  @override
  String get alreadyStarted => 'You already have this chart';

  @override
  String alreadyStartedText(String title, String percent) {
    return 'It’s in your project “$title”, with $percent done.';
  }

  @override
  String get continueProject => 'Continue';

  @override
  String get newProject => 'New project';

  @override
  String get cantSaveProject =>
      'The project couldn’t be saved. The device may be full.';

  @override
  String get cantOpenProject => 'This project can’t be opened';

  @override
  String get inUse => 'It’s open in another window of Labra.';

  @override
  String get damagedProject =>
      'Its file is damaged, and there is no good copy. Nothing was deleted.';

  @override
  String restored(String date) {
    return 'The project file was damaged, so Labra opened its copy from $date. Marks that you made since then may be missing.';
  }

  @override
  String get onlyHighlighted => 'Only the highlighted colour is marked.';

  @override
  String amountLeft(String left) {
    return '$left left';
  }

  @override
  String get orderPattern => 'As in the pattern';

  @override
  String get orderNumber => 'By number';

  @override
  String get orderMostLeft => 'Most left to stitch';

  @override
  String get orderNearlyDone => 'Nearly finished';

  @override
  String get sortThreads => 'Sort the threads';

  @override
  String aboutThread(String thread) {
    return 'About $thread';
  }

  @override
  String aboutSkeins(String number) {
    return 'about $number skeins';
  }

  @override
  String lessSkeins(String number) {
    return 'less than $number skeins';
  }

  @override
  String needsOf(String thread, String amount) {
    return '$thread in the whole pattern: $amount';
  }

  @override
  String get whichThread => 'Which thread?';

  @override
  String replaceTitle(String thread) {
    return 'Instead of $thread';
  }

  @override
  String get replace => 'Use another thread';

  @override
  String originalThread(String thread) {
    return 'The pattern says $thread.';
  }

  @override
  String get originalNone => 'The pattern names no thread here.';

  @override
  String get restoreThread => 'Back to what the pattern says';

  @override
  String get whatToBuy => 'What to buy';

  @override
  String get stitchesPerInch => 'Stitches per inch';

  @override
  String get asInPattern => 'As in the pattern';

  @override
  String get countHint =>
      'For Aida, that’s its count. For linen over two threads, it’s half: 14 for a fabric with 28.';

  @override
  String get onlyForLeft => 'Only for what is left to stitch';

  @override
  String get nothingToBuy => 'Nothing more to buy';

  @override
  String needsTotal(String threads, String skeins) {
    return '$threads, $skeins';
  }

  @override
  String threadsNeeded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count threads',
      one: '$count thread',
    );
    return '$_temp0';
  }

  @override
  String skeinCount(int count, String countText) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countText skeins',
      one: '$countText skein',
    );
    return '$_temp0';
  }

  @override
  String beadCount(int count, String countText) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countText pieces',
      one: '$countText piece',
    );
    return '$_temp0';
  }

  @override
  String get copyList => 'Copy the list';

  @override
  String get listCopied =>
      'The list is copied. You can paste it in a message or a note.';

  @override
  String get needsNote =>
      'This is an estimate, with some thread extra for starting, ending and going from one place to the next. It counts with skeins of 8 metres, and 10 for Madeira. If the number is close to the next whole skein, buy one more.';

  @override
  String get progressTitle => 'Progress';

  @override
  String get today => 'Today';

  @override
  String get stitchesLeft => 'Left';

  @override
  String get expectedEnd => 'Expected finish';

  @override
  String get allFinished => 'Everything is done';

  @override
  String atThisPace(int count, String countText) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'If you go on with about $countText stitches a day, as in the last four weeks',
      one:
          'If you go on with about $countText stitch a day, as in the last four weeks',
    );
    return '$_temp0';
  }

  @override
  String get notKnownYet => 'Not known yet';

  @override
  String get needsDays =>
      'Labra needs at least three days with stitches in the last four weeks.';

  @override
  String get byKind => 'By kind of stitch';

  @override
  String get backstitchSteps => 'Backstitch';

  @override
  String doneOfAll(String done, String all) {
    return '$done of $all';
  }

  @override
  String get stitchesPerDay => 'Stitches per day';

  @override
  String inThisMonth(String stitches) {
    return '$stitches in this month';
  }

  @override
  String withoutDay(int count, String countText) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countText stitches were done earlier, and have no day.',
      one: '$countText stitch was done earlier, and has no day.',
    );
    return '$_temp0';
  }

  @override
  String get stitchedEarlier => 'Stitched earlier';

  @override
  String get earlierText =>
      'Did you stitch these earlier, and only mark them on this day? Then choose “Stitched earlier”. They stay done, but no longer count for this day or for your pace. You can’t undo that.';

  @override
  String get moreForProject => 'More for this project';

  @override
  String get correctChart => 'Correct the chart';

  @override
  String get cameCloser => 'That was too small to hit. Tap again.';

  @override
  String get inThisChart => 'In this chart';

  @override
  String get removeStitch => 'Remove a stitch';

  @override
  String get hintCross => 'Tap a square. A drag moves the chart.';

  @override
  String get hintCorner =>
      'Tap in the square, near the corner that the stitch fills.';

  @override
  String get hintHalf =>
      'Tap in the square, near a corner where the stitch starts or ends.';

  @override
  String get hintLineStart =>
      'Tap the corner of a square where the line starts.';

  @override
  String get hintLineEnd =>
      'Tap the corner where it ends. To start elsewhere, tap the dot.';

  @override
  String get hintKnot => 'Tap the middle, an edge or a corner of a square.';

  @override
  String get hintErase =>
      'Tap what doesn’t belong there. Of a line, this removes one step.';

  @override
  String get status => 'Status';

  @override
  String get statusPlanned => 'Planned';

  @override
  String get statusActive => 'In progress';

  @override
  String get statusPaused => 'Paused';

  @override
  String get statusFinished => 'Finished';

  @override
  String get nothingLeft => 'All done';

  @override
  String lastMarked(String when) {
    return 'last marked $when';
  }

  @override
  String get whichCopy => 'Which one do you want?';

  @override
  String whichCopyText(String title) {
    return '“$title” is already on this device, with other marks.';
  }

  @override
  String get copyHere => 'The one on this device';

  @override
  String get copyHereNewer => 'The one on this device (newer)';

  @override
  String get copyThere => 'The copy you’re opening';

  @override
  String get copyThereNewer => 'The copy you’re opening (newer)';

  @override
  String get copyReplaces => 'It takes the place of the one on this device.';

  @override
  String get keepBoth => 'Keep both';

  @override
  String get keepBothText => 'The copy becomes a second project.';

  @override
  String get deleteBackups => 'Its copies in your Google Drive stay.';

  @override
  String get backup => 'Backup';

  @override
  String get getFromDrive => 'Get projects from Google Drive';

  @override
  String get backupTitle =>
      'Keep a copy of your projects in your own Google Drive';

  @override
  String get backupIntro =>
      'When you leave a project, Labra copies it to a folder named Labra in your Google Drive, with all your marks. You can open it again on this or another device.\n\nLabra can only see files that it made itself, and nobody else gets your projects.\n\nA project has its pattern in it. If you bought the pattern, please don’t share the folder.';

  @override
  String get allowAccess =>
      'Choose your Google account and allow access to continue.';

  @override
  String get connectDrive => 'Connect Google Drive';

  @override
  String get notConnected => 'Google Drive isn’t connected';

  @override
  String get almostDone => 'Almost done';

  @override
  String get closePage => 'You can close this page and go back to Labra.';

  @override
  String get backingUp => 'Backing up…';

  @override
  String get backedUp => 'Everything is backed up.';

  @override
  String waitingCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count projects are waiting for their copy',
      one: '1 project is waiting for its copy',
    );
    return '$_temp0';
  }

  @override
  String get backUpNow => 'Back up now';

  @override
  String get disconnect => 'Disconnect';

  @override
  String get disconnectQuestion => 'Disconnect Google Drive?';

  @override
  String get disconnectText =>
      'New marks will no longer be copied. The copies you have stay in your Google Drive.';

  @override
  String get yourBackups => 'Your copies';

  @override
  String backupsKept(int count) {
    return 'For each device, Labra keeps the last copy of a day, for the last $count days with changes.';
  }

  @override
  String get refresh => 'Refresh';

  @override
  String get noBackups => 'There are none yet.';

  @override
  String lastBackup(String when) {
    return 'last copy $when';
  }

  @override
  String get openCopy => 'Open';

  @override
  String openCopyOf(String when) {
    return 'Open the copy of $when';
  }

  @override
  String get signedOut =>
      'Google Drive is no longer connected. Connect it again.';

  @override
  String get noBrowser => 'Labra couldn’t open your browser.';

  @override
  String get noAccount =>
      'Add a Google account in the settings of your device first.';

  @override
  String signInFailed(String details) {
    return 'Labra couldn’t sign in with Google. Check your internet connection and try again. ($details)';
  }

  @override
  String get accessNotGiven =>
      'Labra didn’t get access to Google Drive. Connect again and allow it.';

  @override
  String get driveUnreachable =>
      'Google Drive can’t be reached. Check your internet connection.';

  @override
  String get driveFull => 'Your Google Drive is full.';

  @override
  String get driveApiOff =>
      'Google Drive is turned off for this version of Labra.';

  @override
  String get driveNoAccess =>
      'Labra has no access to Google Drive. Disconnect, connect again and allow it.';

  @override
  String get driveFileGone => 'This copy is no longer in Google Drive.';

  @override
  String get driveIncomplete => 'Google Drive didn’t store the whole project.';

  @override
  String googleError(String details) {
    return 'Google returned an error ($details). Try again later.';
  }

  @override
  String get damagedBackup =>
      'This copy is damaged, or it was changed in Google Drive.';

  @override
  String cantBackUpDamaged(String title) {
    return '“$title” is damaged, so there is no new copy of it. Open it to repair it.';
  }

  @override
  String cantBackUpFile(String title) {
    return '“$title” couldn’t be read, so there is no new copy of it.';
  }
}
