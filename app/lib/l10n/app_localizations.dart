import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_it.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('it'),
  ];

  /// No description provided for @tagline.
  ///
  /// In en, this message translates to:
  /// **'Stitch from your chart, and mark what is done'**
  String get tagline;

  /// No description provided for @earlyVersion.
  ///
  /// In en, this message translates to:
  /// **'This is an early version. It opens charts from Bizzilla, Pattern Maker, PCStitch and FlossCross, OXS files and PDF charts.'**
  String get earlyVersion;

  /// No description provided for @about.
  ///
  /// In en, this message translates to:
  /// **'About Labra'**
  String get about;

  /// No description provided for @aboutText.
  ///
  /// In en, this message translates to:
  /// **'Labra is Maltese for needle. The app is free software, under the GNU General Public License, version 3 or later. It comes without any warranty.'**
  String get aboutText;

  /// No description provided for @website.
  ///
  /// In en, this message translates to:
  /// **'Website'**
  String get website;

  /// No description provided for @reportProblem.
  ///
  /// In en, this message translates to:
  /// **'Report a problem'**
  String get reportProblem;

  /// No description provided for @privacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get privacyPolicy;

  /// No description provided for @sourceCode.
  ///
  /// In en, this message translates to:
  /// **'Source code'**
  String get sourceCode;

  /// No description provided for @openChart.
  ///
  /// In en, this message translates to:
  /// **'Open a chart'**
  String get openChart;

  /// No description provided for @opening.
  ///
  /// In en, this message translates to:
  /// **'Opening the chart…'**
  String get opening;

  /// No description provided for @ok.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get ok;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @cantOpen.
  ///
  /// In en, this message translates to:
  /// **'This file can’t be opened'**
  String get cantOpen;

  /// No description provided for @damagedFile.
  ///
  /// In en, this message translates to:
  /// **'It isn’t a chart that Labra knows, or it’s damaged.'**
  String get damagedFile;

  /// No description provided for @unknownVersion.
  ///
  /// In en, this message translates to:
  /// **'This is a file from {program}, in a version that Labra doesn’t know. Reading it anyway could give wrong stitches. If you have {program}, try to save the chart as another version. If the pattern also came as an OXS file, open that one.'**
  String unknownVersion(String program);

  /// No description provided for @damagedFrom.
  ///
  /// In en, this message translates to:
  /// **'This is a file from {program}, but it’s damaged, or made in a way that Labra doesn’t know. Copy or download it again. If you have {program}, open it there and save it anew.'**
  String damagedFrom(String program);

  /// No description provided for @newerFile.
  ///
  /// In en, this message translates to:
  /// **'It was made by a newer version of the program. Update Labra and try again.'**
  String get newerFile;

  /// No description provided for @notYet.
  ///
  /// In en, this message translates to:
  /// **'This is a file from {program}. Labra will open these in a later version.'**
  String notYet(String program);

  /// No description provided for @notYetOxs.
  ///
  /// In en, this message translates to:
  /// **'This is a file from {program}. Labra will open these in a later version. Until then, save the chart as OXS in that program, and open that file here.'**
  String notYetOxs(String program);

  /// No description provided for @useOxs.
  ///
  /// In en, this message translates to:
  /// **'This is a file from {program}, and nobody has published how to read it. Save the chart as OXS in that program, and open that file here.'**
  String useOxs(String program);

  /// No description provided for @cstitchFile.
  ///
  /// In en, this message translates to:
  /// **'This is a Cstitch project. It holds the photo and the steps, but not the finished chart. Open it in Bizzilla and save it there.'**
  String get cstitchFile;

  /// No description provided for @pictureFile.
  ///
  /// In en, this message translates to:
  /// **'This is a picture. Labra needs a chart file.'**
  String get pictureFile;

  /// No description provided for @chooseChart.
  ///
  /// In en, this message translates to:
  /// **'Which chart?'**
  String get chooseChart;

  /// No description provided for @chartNumber.
  ///
  /// In en, this message translates to:
  /// **'Chart {number}'**
  String chartNumber(int number);

  /// No description provided for @checkChart.
  ///
  /// In en, this message translates to:
  /// **'Check the chart'**
  String get checkChart;

  /// No description provided for @chartSize.
  ///
  /// In en, this message translates to:
  /// **'{width} × {height} squares'**
  String chartSize(int width, int height);

  /// No description provided for @noStitches.
  ///
  /// In en, this message translates to:
  /// **'No stitches'**
  String get noStitches;

  /// No description provided for @leftOut.
  ///
  /// In en, this message translates to:
  /// **'Labra left something out'**
  String get leftOut;

  /// No description provided for @goodToKnow.
  ///
  /// In en, this message translates to:
  /// **'Good to know'**
  String get goodToKnow;

  /// No description provided for @nothingLeftOut.
  ///
  /// In en, this message translates to:
  /// **'Labra found nothing in this file that it can’t show.'**
  String get nothingLeftOut;

  /// No description provided for @compareCounts.
  ///
  /// In en, this message translates to:
  /// **'If your pattern has a thread list with numbers, compare them with these.'**
  String get compareCounts;

  /// No description provided for @startStitching.
  ///
  /// In en, this message translates to:
  /// **'Start stitching'**
  String get startStitching;

  /// No description provided for @problemUnknownStitch.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{countText} stitch of a kind that Labra can’t show ({name})} other{{countText} stitches of a kind that Labra can’t show ({name})}}'**
  String problemUnknownStitch(int count, String countText, String name);

  /// No description provided for @problemOutside.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{countText} stitch outside the chart} other{{countText} stitches outside the chart}}'**
  String problemOutside(int count, String countText);

  /// No description provided for @problemUnknownColor.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{countText} stitch without a known colour} other{{countText} stitches without a known colour}}'**
  String problemUnknownColor(int count, String countText);

  /// No description provided for @problemTwice.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{countText} square with two full stitches. Labra shows the last one} other{{countText} squares with two full stitches. Labra shows the last one}}'**
  String problemTwice(int count, String countText);

  /// No description provided for @problemUnclear.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{countText} square with two colours. The file doesn’t say if these are two ¾ stitches, or a ¾ and a ¼. Labra shows two ¾} other{{countText} squares with two colours. The file doesn’t say if these are two ¾ stitches, or a ¾ and a ¼. Labra shows two ¾}}'**
  String problemUnclear(int count, String countText);

  /// No description provided for @problemOther.
  ///
  /// In en, this message translates to:
  /// **'Texts or pictures in the file that Labra doesn’t show'**
  String get problemOther;

  /// No description provided for @specialStitches.
  ///
  /// In en, this message translates to:
  /// **'specialty stitches'**
  String get specialStitches;

  /// No description provided for @curvedLines.
  ///
  /// In en, this message translates to:
  /// **'curved lines'**
  String get curvedLines;

  /// No description provided for @problemUntested.
  ///
  /// In en, this message translates to:
  /// **'Labra hasn’t been tested with real files from {program}. Compare the chart with the original before you start.'**
  String problemUntested(String program);

  /// No description provided for @problemUntestedOxs.
  ///
  /// In en, this message translates to:
  /// **'Labra hasn’t been tested enough with files from {program}. Compare the chart with the original before you start. If something is wrong, save it as OXS there, and open that file here.'**
  String problemUntestedOxs(String program);

  /// No description provided for @ownSymbols.
  ///
  /// In en, this message translates to:
  /// **'Labra can’t use the symbols of this file, so it chose its own. They may differ from your printed chart.'**
  String get ownSymbols;

  /// No description provided for @someOwnSymbols.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Labra found no symbol for {count} colour, so it chose one.} other{Labra found no symbol for {count} colours, so it chose some.}} Your printed chart may look different there.'**
  String someOwnSymbols(int count);

  /// No description provided for @readingPdf.
  ///
  /// In en, this message translates to:
  /// **'Reading the PDF…'**
  String get readingPdf;

  /// No description provided for @readingPdfLong.
  ///
  /// In en, this message translates to:
  /// **'This can take a while for a large pattern.'**
  String get readingPdfLong;

  /// No description provided for @damagedPdf.
  ///
  /// In en, this message translates to:
  /// **'This PDF is damaged, or made in a way that Labra can’t read. Copy or download it again.'**
  String get damagedPdf;

  /// No description provided for @pdfPassword.
  ///
  /// In en, this message translates to:
  /// **'This PDF has a password'**
  String get pdfPassword;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @wrongPassword.
  ///
  /// In en, this message translates to:
  /// **'This isn’t the right password.'**
  String get wrongPassword;

  /// No description provided for @showPassword.
  ///
  /// In en, this message translates to:
  /// **'Show the password'**
  String get showPassword;

  /// No description provided for @hidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide the password'**
  String get hidePassword;

  /// No description provided for @open.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get open;

  /// No description provided for @noChartFound.
  ///
  /// In en, this message translates to:
  /// **'No chart found'**
  String get noChartFound;

  /// No description provided for @noChartFoundText.
  ///
  /// In en, this message translates to:
  /// **'Labra found no chart in this PDF by itself. If there is one, you can show Labra where it is. This works with clear pictures, but not yet with scans or photos of paper.'**
  String get noChartFoundText;

  /// No description provided for @showChart.
  ///
  /// In en, this message translates to:
  /// **'Show the chart'**
  String get showChart;

  /// No description provided for @showChartHint.
  ///
  /// In en, this message translates to:
  /// **'Move the corners to the outer edge of the squares, without the numbers around them.'**
  String get showChartHint;

  /// No description provided for @chartOnPage.
  ///
  /// In en, this message translates to:
  /// **'A part of the chart is on this page'**
  String get chartOnPage;

  /// No description provided for @squaresAcross.
  ///
  /// In en, this message translates to:
  /// **'Columns'**
  String get squaresAcross;

  /// No description provided for @squaresDown.
  ///
  /// In en, this message translates to:
  /// **'Rows'**
  String get squaresDown;

  /// No description provided for @firstColumn.
  ///
  /// In en, this message translates to:
  /// **'First column'**
  String get firstColumn;

  /// No description provided for @firstRow.
  ///
  /// In en, this message translates to:
  /// **'First row'**
  String get firstRow;

  /// No description provided for @firstSquareHint.
  ///
  /// In en, this message translates to:
  /// **'If the chart goes over several pages, show it on each one. The first column and row say where a page belongs: after a page with columns 1 to 60, the next one starts at column 61.'**
  String get firstSquareHint;

  /// No description provided for @cantCountSquares.
  ///
  /// In en, this message translates to:
  /// **'Labra can’t count the squares here. Move the corners, or type the numbers.'**
  String get cantCountSquares;

  /// No description provided for @readChart.
  ///
  /// In en, this message translates to:
  /// **'Read the chart'**
  String get readChart;

  /// No description provided for @noStitchesThere.
  ///
  /// In en, this message translates to:
  /// **'Labra found no stitches there. Check the corners and the numbers.'**
  String get noStitchesThere;

  /// No description provided for @pageNumber.
  ///
  /// In en, this message translates to:
  /// **'Page {page} of {all}'**
  String pageNumber(int page, int all);

  /// No description provided for @previousPage.
  ///
  /// In en, this message translates to:
  /// **'Previous page'**
  String get previousPage;

  /// No description provided for @nextPage.
  ///
  /// In en, this message translates to:
  /// **'Next page'**
  String get nextPage;

  /// No description provided for @seePdf.
  ///
  /// In en, this message translates to:
  /// **'See the PDF'**
  String get seePdf;

  /// No description provided for @chartWrong.
  ///
  /// In en, this message translates to:
  /// **'The chart isn’t right'**
  String get chartWrong;

  /// No description provided for @checkThis.
  ///
  /// In en, this message translates to:
  /// **'Please check this'**
  String get checkThis;

  /// No description provided for @pdfNote.
  ///
  /// In en, this message translates to:
  /// **'A PDF only says what is drawn where. Labra worked out the rest, so compare a few places with your pattern before you start. You can correct single stitches later.'**
  String get pdfNote;

  /// No description provided for @tapToCorrect.
  ///
  /// In en, this message translates to:
  /// **'Tap a line to correct it.'**
  String get tapToCorrect;

  /// No description provided for @symbolsWithoutThread.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} symbol or colour has no thread yet. Tap it below to choose one} other{{count} symbols or colours have no thread yet. Tap them below to choose}}'**
  String symbolsWithoutThread(int count);

  /// No description provided for @linesWithoutThread.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} kind of backstitch has no thread yet. Tap it below to choose one} other{{count} kinds of backstitch have no thread yet. Tap them below to choose}}'**
  String linesWithoutThread(int count);

  /// No description provided for @threadsNotOnChart.
  ///
  /// In en, this message translates to:
  /// **'In the PDF’s thread list, but not found on the chart: {names}. Stitches may be missing'**
  String threadsNotOnChart(String names);

  /// No description provided for @problemUnclearSquare.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{countText} square that can be read in two ways. Labra shows one of them} other{{countText} squares that can be read in two ways. Labra shows one of them}}'**
  String problemUnclearSquare(int count, String countText);

  /// No description provided for @guessedThreads.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} thread was chosen only by its colour. It’s marked below} other{{count} threads were chosen only by their colour. They’re marked below}}'**
  String guessedThreads(int count);

  /// No description provided for @countsMatch.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{The number of stitches in the PDF’s thread list is the same as here.} other{All {count} numbers of stitches in the PDF’s thread list are the same as here.}}'**
  String countsMatch(int count);

  /// No description provided for @countsDiffer.
  ///
  /// In en, this message translates to:
  /// **'{count} of {all} numbers of stitches in the PDF’s thread list are different here. They’re marked below'**
  String countsDiffer(int count, int all);

  /// No description provided for @listSays.
  ///
  /// In en, this message translates to:
  /// **'The PDF’s list says {number}'**
  String listSays(String number);

  /// No description provided for @chosenByColor.
  ///
  /// In en, this message translates to:
  /// **'Chosen by its colour. Please check'**
  String get chosenByColor;

  /// No description provided for @noThreadYet.
  ///
  /// In en, this message translates to:
  /// **'No thread yet'**
  String get noThreadYet;

  /// No description provided for @halvesNote.
  ///
  /// In en, this message translates to:
  /// **'The PDF doesn’t say which way the ½ stitches go. Labra shows them all like this: /'**
  String get halvesNote;

  /// No description provided for @cornerQuestion.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{countText} symbol is in only one corner of a square. Is that a ¾ or a ¼ stitch?} other{{countText} symbols are in only one corner of a square. Are these ¾ or ¼ stitches?}}'**
  String cornerQuestion(int count, String countText);

  /// No description provided for @chooseThread.
  ///
  /// In en, this message translates to:
  /// **'Choose the thread'**
  String get chooseThread;

  /// No description provided for @whatIsIt.
  ///
  /// In en, this message translates to:
  /// **'What is it?'**
  String get whatIsIt;

  /// No description provided for @crossOrPart.
  ///
  /// In en, this message translates to:
  /// **'Cross or part stitch'**
  String get crossOrPart;

  /// No description provided for @notAStitch.
  ///
  /// In en, this message translates to:
  /// **'Not a stitch'**
  String get notAStitch;

  /// No description provided for @inPdfList.
  ///
  /// In en, this message translates to:
  /// **'In the PDF’s thread list'**
  String get inPdfList;

  /// No description provided for @similarThreads.
  ///
  /// In en, this message translates to:
  /// **'Most like its colour'**
  String get similarThreads;

  /// No description provided for @allThreads.
  ///
  /// In en, this message translates to:
  /// **'Threads of DMC, Anchor, Madeira and Cosmo'**
  String get allThreads;

  /// No description provided for @useAsTyped.
  ///
  /// In en, this message translates to:
  /// **'Use “{text}”'**
  String useAsTyped(String text);

  /// No description provided for @chartLabel.
  ///
  /// In en, this message translates to:
  /// **'Chart, {width} by {height} squares'**
  String chartLabel(int width, int height);

  /// No description provided for @overview.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get overview;

  /// No description provided for @threads.
  ///
  /// In en, this message translates to:
  /// **'Threads'**
  String get threads;

  /// No description provided for @threadCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} colour} other{{count} colours}}'**
  String threadCount(int count);

  /// No description provided for @findThread.
  ///
  /// In en, this message translates to:
  /// **'Find a number or name'**
  String get findThread;

  /// No description provided for @noThreadFound.
  ///
  /// In en, this message translates to:
  /// **'No thread has this number or name.'**
  String get noThreadFound;

  /// No description provided for @unnamedColor.
  ///
  /// In en, this message translates to:
  /// **'Colour {number}'**
  String unnamedColor(int number);

  /// No description provided for @strands.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} strand} other{{count} strands}}'**
  String strands(int count);

  /// No description provided for @fullStitches.
  ///
  /// In en, this message translates to:
  /// **'full'**
  String get fullStitches;

  /// No description provided for @partStitches.
  ///
  /// In en, this message translates to:
  /// **'part'**
  String get partStitches;

  /// No description provided for @backstitches.
  ///
  /// In en, this message translates to:
  /// **'backstitch'**
  String get backstitches;

  /// No description provided for @knotStitches.
  ///
  /// In en, this message translates to:
  /// **'knots'**
  String get knotStitches;

  /// No description provided for @beadStitches.
  ///
  /// In en, this message translates to:
  /// **'beads'**
  String get beadStitches;

  /// No description provided for @backstitchLength.
  ///
  /// In en, this message translates to:
  /// **'{length} squares of backstitch'**
  String backstitchLength(String length);

  /// No description provided for @allDone.
  ///
  /// In en, this message translates to:
  /// **'all done'**
  String get allDone;

  /// No description provided for @layerEverything.
  ///
  /// In en, this message translates to:
  /// **'Everything'**
  String get layerEverything;

  /// No description provided for @layerCrosses.
  ///
  /// In en, this message translates to:
  /// **'Crosses only'**
  String get layerCrosses;

  /// No description provided for @layerLines.
  ///
  /// In en, this message translates to:
  /// **'Backstitch only'**
  String get layerLines;

  /// No description provided for @layerLinesOver.
  ///
  /// In en, this message translates to:
  /// **'Backstitch over faded crosses'**
  String get layerLinesOver;

  /// No description provided for @layerBeads.
  ///
  /// In en, this message translates to:
  /// **'Beads only'**
  String get layerBeads;

  /// No description provided for @layerBeadsOver.
  ///
  /// In en, this message translates to:
  /// **'Beads over faded crosses'**
  String get layerBeadsOver;

  /// No description provided for @view.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get view;

  /// No description provided for @squares.
  ///
  /// In en, this message translates to:
  /// **'Squares'**
  String get squares;

  /// No description provided for @colorsAndSymbols.
  ///
  /// In en, this message translates to:
  /// **'Colours and symbols'**
  String get colorsAndSymbols;

  /// No description provided for @symbolsOnly.
  ///
  /// In en, this message translates to:
  /// **'Symbols'**
  String get symbolsOnly;

  /// No description provided for @colorsOnly.
  ///
  /// In en, this message translates to:
  /// **'Colours'**
  String get colorsOnly;

  /// No description provided for @highlighting.
  ///
  /// In en, this message translates to:
  /// **'Highlighting'**
  String get highlighting;

  /// No description provided for @highlightColor.
  ///
  /// In en, this message translates to:
  /// **'Highlight colour'**
  String get highlightColor;

  /// No description provided for @highlightColorNumber.
  ///
  /// In en, this message translates to:
  /// **'Highlight colour {number}'**
  String highlightColorNumber(int number);

  /// No description provided for @otherStitches.
  ///
  /// In en, this message translates to:
  /// **'Other stitches'**
  String get otherStitches;

  /// No description provided for @restFaded.
  ///
  /// In en, this message translates to:
  /// **'Faded'**
  String get restFaded;

  /// No description provided for @restGray.
  ///
  /// In en, this message translates to:
  /// **'Grey'**
  String get restGray;

  /// No description provided for @restHidden.
  ///
  /// In en, this message translates to:
  /// **'Hidden'**
  String get restHidden;

  /// No description provided for @fading.
  ///
  /// In en, this message translates to:
  /// **'How faded'**
  String get fading;

  /// No description provided for @onlyLeft.
  ///
  /// In en, this message translates to:
  /// **'Highlight only what is left to stitch'**
  String get onlyLeft;

  /// No description provided for @backstitchColors.
  ///
  /// In en, this message translates to:
  /// **'Backstitch colours'**
  String get backstitchColors;

  /// No description provided for @linesThread.
  ///
  /// In en, this message translates to:
  /// **'Thread'**
  String get linesThread;

  /// No description provided for @linesFile.
  ///
  /// In en, this message translates to:
  /// **'From the file'**
  String get linesFile;

  /// No description provided for @linesBright.
  ///
  /// In en, this message translates to:
  /// **'Bright'**
  String get linesBright;

  /// No description provided for @alsoShow.
  ///
  /// In en, this message translates to:
  /// **'Also show'**
  String get alsoShow;

  /// No description provided for @showParts.
  ///
  /// In en, this message translates to:
  /// **'Part stitches'**
  String get showParts;

  /// No description provided for @showOrnaments.
  ///
  /// In en, this message translates to:
  /// **'Knots and beads'**
  String get showOrnaments;

  /// No description provided for @showCenter.
  ///
  /// In en, this message translates to:
  /// **'Centre lines'**
  String get showCenter;

  /// No description provided for @highlight.
  ///
  /// In en, this message translates to:
  /// **'Highlight'**
  String get highlight;

  /// No description provided for @stopHighlighting.
  ///
  /// In en, this message translates to:
  /// **'Stop highlighting'**
  String get stopHighlighting;

  /// No description provided for @highlightedLeft.
  ///
  /// In en, this message translates to:
  /// **'{all} left · {here} on screen'**
  String highlightedLeft(String all, String here);

  /// No description provided for @highlightedAll.
  ///
  /// In en, this message translates to:
  /// **'{all} in the chart · {here} on screen'**
  String highlightedAll(String all, String here);

  /// No description provided for @notInView.
  ///
  /// In en, this message translates to:
  /// **'Nothing to highlight in this view'**
  String get notInView;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// No description provided for @nextHint.
  ///
  /// In en, this message translates to:
  /// **'Go to the nearest stitch of this colour that isn’t on screen'**
  String get nextHint;

  /// No description provided for @allOnScreen.
  ///
  /// In en, this message translates to:
  /// **'All stitches of this colour are on screen.'**
  String get allOnScreen;

  /// No description provided for @wholeThread.
  ///
  /// In en, this message translates to:
  /// **'All symbols of this thread'**
  String get wholeThread;

  /// No description provided for @place.
  ///
  /// In en, this message translates to:
  /// **'Column {column}, row {row}'**
  String place(int column, int row);

  /// No description provided for @emptySquare.
  ///
  /// In en, this message translates to:
  /// **'Nothing to stitch here'**
  String get emptySquare;

  /// No description provided for @stitchFull.
  ///
  /// In en, this message translates to:
  /// **'Full stitch'**
  String get stitchFull;

  /// No description provided for @stitchHalf.
  ///
  /// In en, this message translates to:
  /// **'Half stitch'**
  String get stitchHalf;

  /// No description provided for @stitchQuarter.
  ///
  /// In en, this message translates to:
  /// **'¼ stitch'**
  String get stitchQuarter;

  /// No description provided for @stitchThreeQuarter.
  ///
  /// In en, this message translates to:
  /// **'¾ stitch'**
  String get stitchThreeQuarter;

  /// No description provided for @stitchPetite.
  ///
  /// In en, this message translates to:
  /// **'Petite stitch'**
  String get stitchPetite;

  /// No description provided for @stitchBack.
  ///
  /// In en, this message translates to:
  /// **'Backstitch'**
  String get stitchBack;

  /// No description provided for @stitchStraight.
  ///
  /// In en, this message translates to:
  /// **'Straight stitch'**
  String get stitchStraight;

  /// No description provided for @stitchKnot.
  ///
  /// In en, this message translates to:
  /// **'French knot'**
  String get stitchKnot;

  /// No description provided for @stitchBead.
  ///
  /// In en, this message translates to:
  /// **'Bead'**
  String get stitchBead;

  /// No description provided for @stitchSequin.
  ///
  /// In en, this message translates to:
  /// **'Sequin'**
  String get stitchSequin;

  /// No description provided for @stitchButton.
  ///
  /// In en, this message translates to:
  /// **'Button'**
  String get stitchButton;

  /// No description provided for @goTo.
  ///
  /// In en, this message translates to:
  /// **'Go to a square'**
  String get goTo;

  /// No description provided for @column.
  ///
  /// In en, this message translates to:
  /// **'Column'**
  String get column;

  /// No description provided for @row.
  ///
  /// In en, this message translates to:
  /// **'Row'**
  String get row;

  /// No description provided for @go.
  ///
  /// In en, this message translates to:
  /// **'Go'**
  String get go;

  /// No description provided for @outOfRange.
  ///
  /// In en, this message translates to:
  /// **'1 to {last}'**
  String outOfRange(int last);

  /// No description provided for @showAll.
  ///
  /// In en, this message translates to:
  /// **'Show the whole chart'**
  String get showAll;

  /// No description provided for @zoomIn.
  ///
  /// In en, this message translates to:
  /// **'Zoom in'**
  String get zoomIn;

  /// No description provided for @zoomOut.
  ///
  /// In en, this message translates to:
  /// **'Zoom out'**
  String get zoomOut;

  /// No description provided for @toolMove.
  ///
  /// In en, this message translates to:
  /// **'Move'**
  String get toolMove;

  /// No description provided for @toolMark.
  ///
  /// In en, this message translates to:
  /// **'Mark stitches'**
  String get toolMark;

  /// No description provided for @toolMarkLocked.
  ///
  /// In en, this message translates to:
  /// **'Mark stitches. Done ones are protected'**
  String get toolMarkLocked;

  /// No description provided for @toolArea.
  ///
  /// In en, this message translates to:
  /// **'Rectangle or 10 × 10 block'**
  String get toolArea;

  /// No description provided for @toolConnected.
  ///
  /// In en, this message translates to:
  /// **'Connected stitches'**
  String get toolConnected;

  /// No description provided for @toolPark.
  ///
  /// In en, this message translates to:
  /// **'Park a thread'**
  String get toolPark;

  /// No description provided for @toolMistake.
  ///
  /// In en, this message translates to:
  /// **'Mistake to unpick'**
  String get toolMistake;

  /// No description provided for @moreTools.
  ///
  /// In en, this message translates to:
  /// **'More tools'**
  String get moreTools;

  /// No description provided for @protectDone.
  ///
  /// In en, this message translates to:
  /// **'Protect done stitches'**
  String get protectDone;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @redo.
  ///
  /// In en, this message translates to:
  /// **'Redo'**
  String get redo;

  /// No description provided for @nothingChosen.
  ///
  /// In en, this message translates to:
  /// **'Nothing to mark here'**
  String get nothingChosen;

  /// No description provided for @stitchCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{countText} stitch} other{{countText} stitches}}'**
  String stitchCount(int count, String countText);

  /// No description provided for @doneOf.
  ///
  /// In en, this message translates to:
  /// **'{count} done'**
  String doneOf(String count);

  /// No description provided for @crosses.
  ///
  /// In en, this message translates to:
  /// **'Crosses'**
  String get crosses;

  /// No description provided for @knots.
  ///
  /// In en, this message translates to:
  /// **'French knots'**
  String get knots;

  /// No description provided for @beads.
  ///
  /// In en, this message translates to:
  /// **'Beads'**
  String get beads;

  /// No description provided for @markDone.
  ///
  /// In en, this message translates to:
  /// **'Mark as done'**
  String get markDone;

  /// No description provided for @markLeft.
  ///
  /// In en, this message translates to:
  /// **'Not done'**
  String get markLeft;

  /// No description provided for @whichStitch.
  ///
  /// In en, this message translates to:
  /// **'Which stitch?'**
  String get whichStitch;

  /// No description provided for @whichCorner.
  ///
  /// In en, this message translates to:
  /// **'Where does the thread wait?'**
  String get whichCorner;

  /// No description provided for @places.
  ///
  /// In en, this message translates to:
  /// **'Parked threads and mistakes'**
  String get places;

  /// No description provided for @parkedThreads.
  ///
  /// In en, this message translates to:
  /// **'Parked threads'**
  String get parkedThreads;

  /// No description provided for @noParked.
  ///
  /// In en, this message translates to:
  /// **'Choose “Park a thread”, and tap the square where it waits, near that corner. Marking the stitch as done ends the parking.'**
  String get noParked;

  /// No description provided for @mistakes.
  ///
  /// In en, this message translates to:
  /// **'Mistakes to unpick'**
  String get mistakes;

  /// No description provided for @noMistakes.
  ///
  /// In en, this message translates to:
  /// **'Choose “Mistake to unpick”, and tap what is wrong. This also works in an empty square.'**
  String get noMistakes;

  /// No description provided for @bareSquare.
  ///
  /// In en, this message translates to:
  /// **'Empty square'**
  String get bareSquare;

  /// No description provided for @removeParked.
  ///
  /// In en, this message translates to:
  /// **'No longer parked'**
  String get removeParked;

  /// No description provided for @removeMistake.
  ///
  /// In en, this message translates to:
  /// **'Unpicked'**
  String get removeMistake;

  /// No description provided for @stateDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get stateDone;

  /// No description provided for @stateMistake.
  ///
  /// In en, this message translates to:
  /// **'To unpick'**
  String get stateMistake;

  /// No description provided for @stateParked.
  ///
  /// In en, this message translates to:
  /// **'Parked at the {corner}'**
  String stateParked(String corner);

  /// No description provided for @cornerTopLeft.
  ///
  /// In en, this message translates to:
  /// **'top left'**
  String get cornerTopLeft;

  /// No description provided for @cornerTopRight.
  ///
  /// In en, this message translates to:
  /// **'top right'**
  String get cornerTopRight;

  /// No description provided for @cornerBottomLeft.
  ///
  /// In en, this message translates to:
  /// **'bottom left'**
  String get cornerBottomLeft;

  /// No description provided for @cornerBottomRight.
  ///
  /// In en, this message translates to:
  /// **'bottom right'**
  String get cornerBottomRight;

  /// No description provided for @doneStitches.
  ///
  /// In en, this message translates to:
  /// **'Done stitches'**
  String get doneStitches;

  /// No description provided for @doneFaded.
  ///
  /// In en, this message translates to:
  /// **'Pale'**
  String get doneFaded;

  /// No description provided for @doneFilled.
  ///
  /// In en, this message translates to:
  /// **'Thread colour'**
  String get doneFilled;

  /// No description provided for @doneCrossed.
  ///
  /// In en, this message translates to:
  /// **'Crossed out'**
  String get doneCrossed;

  /// No description provided for @doneHidden.
  ///
  /// In en, this message translates to:
  /// **'Hidden'**
  String get doneHidden;

  /// No description provided for @moreForColor.
  ///
  /// In en, this message translates to:
  /// **'More for this colour'**
  String get moreForColor;

  /// No description provided for @markAllDone.
  ///
  /// In en, this message translates to:
  /// **'Mark all as done'**
  String get markAllDone;

  /// No description provided for @markAllLeft.
  ///
  /// In en, this message translates to:
  /// **'Mark all as not done'**
  String get markAllLeft;

  /// No description provided for @markAllDoneQuestion.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Mark {countText} stitch of {thread} as done?} other{Mark {countText} stitches of {thread} as done?}}'**
  String markAllDoneQuestion(int count, String countText, String thread);

  /// No description provided for @markAllLeftQuestion.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Mark {countText} stitch of {thread} as not done?} other{Mark {countText} stitches of {thread} as not done?}}'**
  String markAllLeftQuestion(int count, String countText, String thread);

  /// No description provided for @markAllText.
  ///
  /// In en, this message translates to:
  /// **'This is for the whole chart, not only for what is on screen. You can undo it.'**
  String get markAllText;

  /// No description provided for @nothingToMark.
  ///
  /// In en, this message translates to:
  /// **'There is nothing to change.'**
  String get nothingToMark;

  /// No description provided for @doneLocked.
  ///
  /// In en, this message translates to:
  /// **'Done stitches are protected.'**
  String get doneLocked;

  /// No description provided for @allowChanges.
  ///
  /// In en, this message translates to:
  /// **'Stop protecting'**
  String get allowChanges;

  /// No description provided for @alreadyDone.
  ///
  /// In en, this message translates to:
  /// **'This stitch is already done.'**
  String get alreadyDone;

  /// No description provided for @onlyCrosses.
  ///
  /// In en, this message translates to:
  /// **'Threads can only be parked in squares with a stitch.'**
  String get onlyCrosses;

  /// No description provided for @progress.
  ///
  /// In en, this message translates to:
  /// **'{percent} done · {left} left'**
  String progress(String percent, String left);

  /// No description provided for @notSaved.
  ///
  /// In en, this message translates to:
  /// **'Your last marks couldn’t be saved. The device may be full. Make some room, and try again.'**
  String get notSaved;

  /// No description provided for @tryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get tryAgain;

  /// No description provided for @yourProjects.
  ///
  /// In en, this message translates to:
  /// **'Your projects'**
  String get yourProjects;

  /// No description provided for @percentDone.
  ///
  /// In en, this message translates to:
  /// **'{percent} done'**
  String percentDone(String percent);

  /// No description provided for @lastOpened.
  ///
  /// In en, this message translates to:
  /// **'last opened {date}'**
  String lastOpened(String date);

  /// No description provided for @options.
  ///
  /// In en, this message translates to:
  /// **'Options for {title}'**
  String options(String title);

  /// No description provided for @rename.
  ///
  /// In en, this message translates to:
  /// **'Change the name'**
  String get rename;

  /// No description provided for @projectName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get projectName;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @saveCopy.
  ///
  /// In en, this message translates to:
  /// **'Save a copy'**
  String get saveCopy;

  /// No description provided for @copySaved.
  ///
  /// In en, this message translates to:
  /// **'The copy is saved, with all your marks.'**
  String get copySaved;

  /// No description provided for @copyFailed.
  ///
  /// In en, this message translates to:
  /// **'The copy couldn’t be saved.'**
  String get copyFailed;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @deleteQuestion.
  ///
  /// In en, this message translates to:
  /// **'Delete “{title}”?'**
  String deleteQuestion(String title);

  /// No description provided for @deleteText.
  ///
  /// In en, this message translates to:
  /// **'This also deletes your marks: {percent} is done. You can’t undo it. To keep them, save a copy first.'**
  String deleteText(String percent);

  /// No description provided for @alreadyStarted.
  ///
  /// In en, this message translates to:
  /// **'You already have this chart'**
  String get alreadyStarted;

  /// No description provided for @alreadyStartedText.
  ///
  /// In en, this message translates to:
  /// **'It’s in your project “{title}”, with {percent} done.'**
  String alreadyStartedText(String title, String percent);

  /// No description provided for @continueProject.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueProject;

  /// No description provided for @newProject.
  ///
  /// In en, this message translates to:
  /// **'New project'**
  String get newProject;

  /// No description provided for @cantSaveProject.
  ///
  /// In en, this message translates to:
  /// **'The project couldn’t be saved. The device may be full.'**
  String get cantSaveProject;

  /// No description provided for @cantOpenProject.
  ///
  /// In en, this message translates to:
  /// **'This project can’t be opened'**
  String get cantOpenProject;

  /// No description provided for @inUse.
  ///
  /// In en, this message translates to:
  /// **'It’s open in another window of Labra.'**
  String get inUse;

  /// No description provided for @damagedProject.
  ///
  /// In en, this message translates to:
  /// **'Its file is damaged, and there is no good copy. Nothing was deleted.'**
  String get damagedProject;

  /// No description provided for @restored.
  ///
  /// In en, this message translates to:
  /// **'The project file was damaged, so Labra opened its copy from {date}. Marks that you made since then may be missing.'**
  String restored(String date);

  /// No description provided for @onlyHighlighted.
  ///
  /// In en, this message translates to:
  /// **'Only the highlighted colour is marked.'**
  String get onlyHighlighted;

  /// No description provided for @amountLeft.
  ///
  /// In en, this message translates to:
  /// **'{left} left'**
  String amountLeft(String left);

  /// No description provided for @orderPattern.
  ///
  /// In en, this message translates to:
  /// **'As in the pattern'**
  String get orderPattern;

  /// No description provided for @orderNumber.
  ///
  /// In en, this message translates to:
  /// **'By number'**
  String get orderNumber;

  /// No description provided for @orderMostLeft.
  ///
  /// In en, this message translates to:
  /// **'Most left to stitch'**
  String get orderMostLeft;

  /// No description provided for @orderNearlyDone.
  ///
  /// In en, this message translates to:
  /// **'Nearly finished'**
  String get orderNearlyDone;

  /// No description provided for @sortThreads.
  ///
  /// In en, this message translates to:
  /// **'Sort the threads'**
  String get sortThreads;

  /// No description provided for @aboutThread.
  ///
  /// In en, this message translates to:
  /// **'About {thread}'**
  String aboutThread(String thread);

  /// No description provided for @aboutSkeins.
  ///
  /// In en, this message translates to:
  /// **'about {number} skeins'**
  String aboutSkeins(String number);

  /// No description provided for @lessSkeins.
  ///
  /// In en, this message translates to:
  /// **'less than {number} skeins'**
  String lessSkeins(String number);

  /// No description provided for @needsOf.
  ///
  /// In en, this message translates to:
  /// **'{thread} in the whole pattern: {amount}'**
  String needsOf(String thread, String amount);

  /// No description provided for @whichThread.
  ///
  /// In en, this message translates to:
  /// **'Which thread?'**
  String get whichThread;

  /// No description provided for @replaceTitle.
  ///
  /// In en, this message translates to:
  /// **'Instead of {thread}'**
  String replaceTitle(String thread);

  /// No description provided for @replace.
  ///
  /// In en, this message translates to:
  /// **'Use another thread'**
  String get replace;

  /// No description provided for @originalThread.
  ///
  /// In en, this message translates to:
  /// **'The pattern says {thread}.'**
  String originalThread(String thread);

  /// No description provided for @originalNone.
  ///
  /// In en, this message translates to:
  /// **'The pattern names no thread here.'**
  String get originalNone;

  /// No description provided for @restoreThread.
  ///
  /// In en, this message translates to:
  /// **'Back to what the pattern says'**
  String get restoreThread;

  /// No description provided for @whatToBuy.
  ///
  /// In en, this message translates to:
  /// **'What to buy'**
  String get whatToBuy;

  /// No description provided for @stitchesPerInch.
  ///
  /// In en, this message translates to:
  /// **'Stitches per inch'**
  String get stitchesPerInch;

  /// No description provided for @asInPattern.
  ///
  /// In en, this message translates to:
  /// **'As in the pattern'**
  String get asInPattern;

  /// No description provided for @countHint.
  ///
  /// In en, this message translates to:
  /// **'For Aida, that’s its count. For linen over two threads, it’s half: 14 for a fabric with 28.'**
  String get countHint;

  /// No description provided for @onlyForLeft.
  ///
  /// In en, this message translates to:
  /// **'Only for what is left to stitch'**
  String get onlyForLeft;

  /// No description provided for @nothingToBuy.
  ///
  /// In en, this message translates to:
  /// **'Nothing more to buy'**
  String get nothingToBuy;

  /// No description provided for @needsTotal.
  ///
  /// In en, this message translates to:
  /// **'{threads}, {skeins}'**
  String needsTotal(String threads, String skeins);

  /// No description provided for @threadsNeeded.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} thread} other{{count} threads}}'**
  String threadsNeeded(int count);

  /// No description provided for @skeinCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{countText} skein} other{{countText} skeins}}'**
  String skeinCount(int count, String countText);

  /// No description provided for @beadCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{countText} piece} other{{countText} pieces}}'**
  String beadCount(int count, String countText);

  /// No description provided for @copyList.
  ///
  /// In en, this message translates to:
  /// **'Copy the list'**
  String get copyList;

  /// No description provided for @listCopied.
  ///
  /// In en, this message translates to:
  /// **'The list is copied. You can paste it in a message or a note.'**
  String get listCopied;

  /// No description provided for @needsNote.
  ///
  /// In en, this message translates to:
  /// **'This is an estimate, with some thread extra for starting, ending and going from one place to the next. It counts with skeins of 8 metres, and 10 for Madeira. If the number is close to the next whole skein, buy one more.'**
  String get needsNote;

  /// No description provided for @progressTitle.
  ///
  /// In en, this message translates to:
  /// **'Progress'**
  String get progressTitle;

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// No description provided for @stitchesLeft.
  ///
  /// In en, this message translates to:
  /// **'Left'**
  String get stitchesLeft;

  /// No description provided for @expectedEnd.
  ///
  /// In en, this message translates to:
  /// **'Expected finish'**
  String get expectedEnd;

  /// No description provided for @allFinished.
  ///
  /// In en, this message translates to:
  /// **'Everything is done'**
  String get allFinished;

  /// No description provided for @atThisPace.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{If you go on with about {countText} stitch a day, as in the last four weeks} other{If you go on with about {countText} stitches a day, as in the last four weeks}}'**
  String atThisPace(int count, String countText);

  /// No description provided for @notKnownYet.
  ///
  /// In en, this message translates to:
  /// **'Not known yet'**
  String get notKnownYet;

  /// No description provided for @needsDays.
  ///
  /// In en, this message translates to:
  /// **'Labra needs at least three days with stitches in the last four weeks.'**
  String get needsDays;

  /// No description provided for @byKind.
  ///
  /// In en, this message translates to:
  /// **'By kind of stitch'**
  String get byKind;

  /// No description provided for @backstitchSteps.
  ///
  /// In en, this message translates to:
  /// **'Backstitch'**
  String get backstitchSteps;

  /// No description provided for @doneOfAll.
  ///
  /// In en, this message translates to:
  /// **'{done} of {all}'**
  String doneOfAll(String done, String all);

  /// No description provided for @stitchesPerDay.
  ///
  /// In en, this message translates to:
  /// **'Stitches per day'**
  String get stitchesPerDay;

  /// No description provided for @inThisMonth.
  ///
  /// In en, this message translates to:
  /// **'{stitches} in this month'**
  String inThisMonth(String stitches);

  /// No description provided for @withoutDay.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{countText} stitch was done earlier, and has no day.} other{{countText} stitches were done earlier, and have no day.}}'**
  String withoutDay(int count, String countText);

  /// No description provided for @stitchedEarlier.
  ///
  /// In en, this message translates to:
  /// **'Stitched earlier'**
  String get stitchedEarlier;

  /// No description provided for @earlierText.
  ///
  /// In en, this message translates to:
  /// **'Did you stitch these earlier, and only mark them on this day? Then choose “Stitched earlier”. They stay done, but no longer count for this day or for your pace. You can’t undo that.'**
  String get earlierText;

  /// No description provided for @moreForProject.
  ///
  /// In en, this message translates to:
  /// **'More for this project'**
  String get moreForProject;

  /// No description provided for @correctChart.
  ///
  /// In en, this message translates to:
  /// **'Correct the chart'**
  String get correctChart;

  /// No description provided for @cameCloser.
  ///
  /// In en, this message translates to:
  /// **'That was too small to hit. Tap again.'**
  String get cameCloser;

  /// No description provided for @inThisChart.
  ///
  /// In en, this message translates to:
  /// **'In this chart'**
  String get inThisChart;

  /// No description provided for @removeStitch.
  ///
  /// In en, this message translates to:
  /// **'Remove a stitch'**
  String get removeStitch;

  /// No description provided for @hintCross.
  ///
  /// In en, this message translates to:
  /// **'Tap a square. A drag moves the chart.'**
  String get hintCross;

  /// No description provided for @hintCorner.
  ///
  /// In en, this message translates to:
  /// **'Tap in the square, near the corner that the stitch fills.'**
  String get hintCorner;

  /// No description provided for @hintHalf.
  ///
  /// In en, this message translates to:
  /// **'Tap in the square, near a corner where the stitch starts or ends.'**
  String get hintHalf;

  /// No description provided for @hintLineStart.
  ///
  /// In en, this message translates to:
  /// **'Tap the corner of a square where the line starts.'**
  String get hintLineStart;

  /// No description provided for @hintLineEnd.
  ///
  /// In en, this message translates to:
  /// **'Tap the corner where it ends. To start elsewhere, tap the dot.'**
  String get hintLineEnd;

  /// No description provided for @hintKnot.
  ///
  /// In en, this message translates to:
  /// **'Tap the middle, an edge or a corner of a square.'**
  String get hintKnot;

  /// No description provided for @hintErase.
  ///
  /// In en, this message translates to:
  /// **'Tap what doesn’t belong there. Of a line, this removes one step.'**
  String get hintErase;

  /// No description provided for @status.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get status;

  /// No description provided for @statusPlanned.
  ///
  /// In en, this message translates to:
  /// **'Planned'**
  String get statusPlanned;

  /// No description provided for @statusActive.
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get statusActive;

  /// No description provided for @statusPaused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get statusPaused;

  /// No description provided for @statusFinished.
  ///
  /// In en, this message translates to:
  /// **'Finished'**
  String get statusFinished;

  /// No description provided for @nothingLeft.
  ///
  /// In en, this message translates to:
  /// **'All done'**
  String get nothingLeft;

  /// No description provided for @lastMarked.
  ///
  /// In en, this message translates to:
  /// **'last marked {when}'**
  String lastMarked(String when);

  /// No description provided for @whichCopy.
  ///
  /// In en, this message translates to:
  /// **'Which one do you want?'**
  String get whichCopy;

  /// No description provided for @whichCopyText.
  ///
  /// In en, this message translates to:
  /// **'“{title}” is already on this device, with other marks.'**
  String whichCopyText(String title);

  /// No description provided for @copyHere.
  ///
  /// In en, this message translates to:
  /// **'The one on this device'**
  String get copyHere;

  /// No description provided for @copyHereNewer.
  ///
  /// In en, this message translates to:
  /// **'The one on this device (newer)'**
  String get copyHereNewer;

  /// No description provided for @copyThere.
  ///
  /// In en, this message translates to:
  /// **'The copy you’re opening'**
  String get copyThere;

  /// No description provided for @copyThereNewer.
  ///
  /// In en, this message translates to:
  /// **'The copy you’re opening (newer)'**
  String get copyThereNewer;

  /// No description provided for @copyReplaces.
  ///
  /// In en, this message translates to:
  /// **'It takes the place of the one on this device.'**
  String get copyReplaces;

  /// No description provided for @keepBoth.
  ///
  /// In en, this message translates to:
  /// **'Keep both'**
  String get keepBoth;

  /// No description provided for @keepBothText.
  ///
  /// In en, this message translates to:
  /// **'The copy becomes a second project.'**
  String get keepBothText;

  /// No description provided for @cantReadFile.
  ///
  /// In en, this message translates to:
  /// **'Labra couldn’t read this file. If it’s online or in another app, save it on this device first, and open it from there.'**
  String get cantReadFile;

  /// No description provided for @help.
  ///
  /// In en, this message translates to:
  /// **'Help'**
  String get help;

  /// No description provided for @trySample.
  ///
  /// In en, this message translates to:
  /// **'Open the sample pattern'**
  String get trySample;

  /// No description provided for @sampleTitle.
  ///
  /// In en, this message translates to:
  /// **'Luzzu, to practise on'**
  String get sampleTitle;

  /// No description provided for @sampleHint.
  ///
  /// In en, this message translates to:
  /// **'The easiest way to learn is the sample pattern: a small luzzu, a fishing boat from Malta. It has every kind of stitch, and you can mark what you like.'**
  String get sampleHint;

  /// No description provided for @saveOxs.
  ///
  /// In en, this message translates to:
  /// **'Save as OXS'**
  String get saveOxs;

  /// No description provided for @saveOxsText.
  ///
  /// In en, this message translates to:
  /// **'Many cross stitch programs can open OXS files. These have no parked threads, mistakes, days or symbols. To move this project to another device, save a copy instead.'**
  String get saveOxsText;

  /// No description provided for @oxsWithProgress.
  ///
  /// In en, this message translates to:
  /// **'With what is done'**
  String get oxsWithProgress;

  /// No description provided for @oxsOnlyChart.
  ///
  /// In en, this message translates to:
  /// **'Only the chart'**
  String get oxsOnlyChart;

  /// No description provided for @oxsSaved.
  ///
  /// In en, this message translates to:
  /// **'The OXS file is saved.'**
  String get oxsSaved;

  /// No description provided for @darkFabric.
  ///
  /// In en, this message translates to:
  /// **'Dark fabric, for the evening'**
  String get darkFabric;

  /// No description provided for @pairs.
  ///
  /// In en, this message translates to:
  /// **'Squares with two colours'**
  String get pairs;

  /// No description provided for @pairsText.
  ///
  /// In en, this message translates to:
  /// **'The file doesn’t say how to stitch these. This changes all of them at once. Your marks stay.'**
  String get pairsText;

  /// No description provided for @pairsSame.
  ///
  /// In en, this message translates to:
  /// **'¾ and ¾'**
  String get pairsSame;

  /// No description provided for @pairsDark.
  ///
  /// In en, this message translates to:
  /// **'Darker ¾, lighter ¼'**
  String get pairsDark;

  /// No description provided for @pairsLight.
  ///
  /// In en, this message translates to:
  /// **'Lighter ¾, darker ¼'**
  String get pairsLight;

  /// No description provided for @buttonSide.
  ///
  /// In en, this message translates to:
  /// **'Buttons beside the chart'**
  String get buttonSide;

  /// No description provided for @sideLeft.
  ///
  /// In en, this message translates to:
  /// **'Left'**
  String get sideLeft;

  /// No description provided for @sideRight.
  ///
  /// In en, this message translates to:
  /// **'Right'**
  String get sideRight;

  /// No description provided for @linesLeft.
  ///
  /// In en, this message translates to:
  /// **'{length} squares long to go, {skeins} of thread'**
  String linesLeft(String length, String skeins);

  /// No description provided for @helpOpen.
  ///
  /// In en, this message translates to:
  /// **'Opening a chart'**
  String get helpOpen;

  /// No description provided for @helpOpenText.
  ///
  /// In en, this message translates to:
  /// **'Labra opens files from Bizzilla, Pattern Maker (.xsd), PCStitch (.pat) and FlossCross, OXS files from many other programs, and PDF charts.\nChoose “Open a chart”. On a phone or tablet you can also share a file from another app to Labra. On a computer you can drop it on the window.\nBefore you start, Labra shows what it found and what it left out. With a PDF, compare a few places with your pattern.\nIf a file can’t be opened, look for the pattern as OXS or PDF. Many programs can save one of these.'**
  String get helpOpenText;

  /// No description provided for @helpMove.
  ///
  /// In en, this message translates to:
  /// **'Finding your way'**
  String get helpMove;

  /// No description provided for @helpMoveText.
  ///
  /// In en, this message translates to:
  /// **'Move the chart with one finger, and zoom with two. While you mark stitches, two fingers move it too.\nWith a mouse, drag it, and zoom with the wheel.\nTap the small overview to go to another part. “Go to a square” takes you to a column and row.\nTap a square with the tool “Move” to see its row and column, and every stitch in it.\nLabra remembers where you were in each project.'**
  String get helpMoveText;

  /// No description provided for @helpMark.
  ///
  /// In en, this message translates to:
  /// **'Marking what is done'**
  String get helpMark;

  /// No description provided for @helpMarkText.
  ///
  /// In en, this message translates to:
  /// **'Choose “Mark stitches” and tap a stitch, or drag over several. A drag that starts on a done stitch takes the marks away.\n“Rectangle or 10 × 10 block” marks a whole area. “Connected stitches” chooses all stitches of one colour that touch each other.\nWhile a colour is highlighted, only that colour is marked.\n“Protect done stitches” keeps a drag from taking marks away.\nYou can undo everything, also on another day.'**
  String get helpMarkText;

  /// No description provided for @helpColor.
  ///
  /// In en, this message translates to:
  /// **'Highlighting a colour'**
  String get helpColor;

  /// No description provided for @helpColorText.
  ///
  /// In en, this message translates to:
  /// **'Tap a colour in the thread list, or hold a stitch on the chart. All its stitches light up, and the rest fades.\n“Next” goes to the nearest one that isn’t on screen.\nUnder “View” you can choose the highlight colour, how much the rest fades, and whether done stitches light up too.'**
  String get helpColorText;

  /// No description provided for @helpLines.
  ///
  /// In en, this message translates to:
  /// **'Backstitch and beads on their own'**
  String get helpLines;

  /// No description provided for @helpLinesText.
  ///
  /// In en, this message translates to:
  /// **'The row of small pictures changes the view: everything, crosses only, backstitch only, or backstitch over faded crosses. A chart with beads has two more.\nIn each view you can only mark what it is for, so you can’t mark a cross by accident.\nTap a line to mark all of it, or drag along it to mark only a part.\nIf dark lines are hard to see on dark crosses, choose “Bright” as the backstitch colours under “View”.'**
  String get helpLinesText;

  /// No description provided for @helpPairs.
  ///
  /// In en, this message translates to:
  /// **'Two stitches in one square'**
  String get helpPairs;

  /// No description provided for @helpPairsText.
  ///
  /// In en, this message translates to:
  /// **'Two ¾ stitches in the same square are two stitches for Labra. Each has its own colour and its own mark.\nTap the side of the square where your stitch is. If the square is small, Labra shows it larger and asks which one you mean.\nWith a highlighted colour, a tap always means the stitch of that colour.\nSome files don’t say if two colours are ¾ and ¾, or ¾ and ¼. Then “View” has a setting for it.'**
  String get helpPairsText;

  /// No description provided for @helpPark.
  ///
  /// In en, this message translates to:
  /// **'Parked threads and mistakes'**
  String get helpPark;

  /// No description provided for @helpParkText.
  ///
  /// In en, this message translates to:
  /// **'With “Park a thread”, tap the square where the thread waits, near its corner. When you mark that stitch as done, it is no longer parked.\nWith “Mistake to unpick”, tap what is wrong.\n“Parked threads and mistakes” at the top lists them all. Tap one to go there.'**
  String get helpParkText;

  /// No description provided for @helpBuy.
  ///
  /// In en, this message translates to:
  /// **'Threads and what to buy'**
  String get helpBuy;

  /// No description provided for @helpBuyText.
  ///
  /// In en, this message translates to:
  /// **'The thread list shows how many stitches of each colour are left. The button beside a thread tells more, such as how much you need. There you can also use another thread instead.\n“What to buy” is in the menu at the top right. It counts the skeins for your fabric and your number of strands. It’s an estimate, with some thread extra.'**
  String get helpBuyText;

  /// No description provided for @helpProgress.
  ///
  /// In en, this message translates to:
  /// **'Progress'**
  String get helpProgress;

  /// No description provided for @helpProgressText.
  ///
  /// In en, this message translates to:
  /// **'Tap the name of the project at the top to see how far you are, what you did on each day, and when you may finish.\nIf you mark stitches that you made long ago, tap that day in the calendar and choose “Stitched earlier”. Then they don’t count for your pace.'**
  String get helpProgressText;

  /// No description provided for @helpCorrect.
  ///
  /// In en, this message translates to:
  /// **'Correcting the chart'**
  String get helpCorrect;

  /// No description provided for @helpCorrectText.
  ///
  /// In en, this message translates to:
  /// **'If something wasn’t read right, choose “Correct the chart” in the menu at the top right. You can add or remove single stitches, lines, knots and beads. Everything that you marked stays.'**
  String get helpCorrectText;

  /// No description provided for @helpView.
  ///
  /// In en, this message translates to:
  /// **'How the chart looks'**
  String get helpView;

  /// No description provided for @helpViewText.
  ///
  /// In en, this message translates to:
  /// **'Under “View” you can choose colours, symbols or both, how done stitches look, and dark fabric for the evening.\nYou can also put the buttons on the left or on the right, for the hand that is free.'**
  String get helpViewText;

  /// No description provided for @helpSave.
  ///
  /// In en, this message translates to:
  /// **'Saving and moving projects'**
  String get helpSave;

  /// No description provided for @helpSaveText.
  ///
  /// In en, this message translates to:
  /// **'Labra saves every mark by itself, only on this device.\n“Save a copy” in the menu of a project makes one file with everything in it. Keep it in a safe place, or open it in Labra on another device. If that device has the project already, you choose which one to go on with.\n“Save as OXS” is for other cross stitch programs.\nIf you remove Labra from this device, your projects can go with it. Save a copy first.'**
  String get helpSaveText;

  /// No description provided for @helpAccess.
  ///
  /// In en, this message translates to:
  /// **'With a screen reader'**
  String get helpAccess;

  /// No description provided for @helpAccessText.
  ///
  /// In en, this message translates to:
  /// **'The chart itself is one large picture. Use “Go to a square” with a column and row. A card then says which stitches are there, and has a button to mark each one.\nThe thread list says how many stitches of each colour are left.'**
  String get helpAccessText;

  /// No description provided for @helpKeys.
  ///
  /// In en, this message translates to:
  /// **'Keyboard shortcuts'**
  String get helpKeys;

  /// No description provided for @keysArrows.
  ///
  /// In en, this message translates to:
  /// **'Arrows'**
  String get keysArrows;

  /// No description provided for @keysShiftArrows.
  ///
  /// In en, this message translates to:
  /// **'Shift+arrows'**
  String get keysShiftArrows;

  /// No description provided for @keysSpace.
  ///
  /// In en, this message translates to:
  /// **'Space'**
  String get keysSpace;

  /// No description provided for @keyOpen.
  ///
  /// In en, this message translates to:
  /// **'Open a chart, from the list of projects'**
  String get keyOpen;

  /// No description provided for @keyArrows.
  ///
  /// In en, this message translates to:
  /// **'Move the chart'**
  String get keyArrows;

  /// No description provided for @keyZoom.
  ///
  /// In en, this message translates to:
  /// **'Zoom in, zoom out, whole chart'**
  String get keyZoom;

  /// No description provided for @keyShiftArrows.
  ///
  /// In en, this message translates to:
  /// **'Choose a square, and go from one to the next'**
  String get keyShiftArrows;

  /// No description provided for @keySpace.
  ///
  /// In en, this message translates to:
  /// **'Mark the chosen square or stitches, as the tool does'**
  String get keySpace;

  /// No description provided for @keyMark.
  ///
  /// In en, this message translates to:
  /// **'Change between moving and marking'**
  String get keyMark;

  /// No description provided for @keyViews.
  ///
  /// In en, this message translates to:
  /// **'Views: everything, crosses, backstitch, beads'**
  String get keyViews;

  /// No description provided for @keyHighlight.
  ///
  /// In en, this message translates to:
  /// **'Highlight the colour of the chosen square, or stop'**
  String get keyHighlight;

  /// No description provided for @keyNext.
  ///
  /// In en, this message translates to:
  /// **'Next highlighted stitch'**
  String get keyNext;

  /// No description provided for @keyEscape.
  ///
  /// In en, this message translates to:
  /// **'Let go of what is chosen or highlighted'**
  String get keyEscape;

  /// No description provided for @keyCorrect.
  ///
  /// In en, this message translates to:
  /// **'Tools, while you correct the chart'**
  String get keyCorrect;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'it'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'it':
      return AppLocalizationsIt();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
