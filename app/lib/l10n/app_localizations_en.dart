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
      'This is an early version. It shows charts from Bizzilla and OXS files. You can’t mark stitches yet.';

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
  String get newerFile =>
      'It was made by a newer version of the program. Update Labra and try again.';

  @override
  String notYet(String program) {
    return 'This is a file from $program. Labra will open these in a later version.';
  }

  @override
  String get pdfNotYet => 'Labra will open PDF charts in a later version.';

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
  String get notEverything => 'Please check this chart';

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
  String get ownSymbols =>
      'This file doesn’t contain its symbols, so Labra chose some. They may differ from your printed chart.';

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
  String get ornaments => 'knots and beads';

  @override
  String backstitchLength(String length) {
    return '$length squares of backstitch';
  }

  @override
  String get allDone => 'All done';

  @override
  String leftOf(String left, String all) {
    return '$left of $all left';
  }

  @override
  String get layerEverything => 'Everything';

  @override
  String get layerCrosses => 'Crosses only';

  @override
  String get layerLines => 'Backstitch only';

  @override
  String get layerLinesOver => 'Backstitch over faded crosses';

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
}
