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
  /// **'This is an early version. It shows charts from Bizzilla and OXS files. You can’t mark stitches yet.'**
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

  /// No description provided for @pdfNotYet.
  ///
  /// In en, this message translates to:
  /// **'Labra will open PDF charts in a later version.'**
  String get pdfNotYet;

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

  /// No description provided for @notEverything.
  ///
  /// In en, this message translates to:
  /// **'Please check this chart'**
  String get notEverything;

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

  /// No description provided for @ownSymbols.
  ///
  /// In en, this message translates to:
  /// **'This file doesn’t contain its symbols, so Labra chose some. They may differ from your printed chart.'**
  String get ownSymbols;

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

  /// No description provided for @ornaments.
  ///
  /// In en, this message translates to:
  /// **'knots and beads'**
  String get ornaments;

  /// No description provided for @backstitchLength.
  ///
  /// In en, this message translates to:
  /// **'{length} squares of backstitch'**
  String backstitchLength(String length);

  /// No description provided for @allDone.
  ///
  /// In en, this message translates to:
  /// **'All done'**
  String get allDone;

  /// No description provided for @leftOf.
  ///
  /// In en, this message translates to:
  /// **'{left} of {all} left'**
  String leftOf(String left, String all);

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
