// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Italian (`it`).
class AppLocalizationsIt extends AppLocalizations {
  AppLocalizationsIt([String locale = 'it']) : super(locale);

  @override
  String get tagline => 'Ricama seguendo lo schema e segna ciò che hai fatto';

  @override
  String get earlyVersion =>
      'Questa è una versione iniziale. Mostra gli schemi dei file Bizzilla e OXS. Non puoi ancora segnare i punti.';

  @override
  String get about => 'Informazioni su Labra';

  @override
  String get aboutText =>
      'Labra significa ago in maltese. L’app è software libero, distribuito con la GNU General Public License, versione 3 o successiva. Non ha alcuna garanzia.';

  @override
  String get openChart => 'Apri uno schema';

  @override
  String get opening => 'Apertura dello schema…';

  @override
  String get ok => 'OK';

  @override
  String get cancel => 'Annulla';

  @override
  String get close => 'Chiudi';

  @override
  String get cantOpen => 'Impossibile aprire questo file';

  @override
  String get damagedFile =>
      'Non è uno schema che Labra conosce, oppure è danneggiato.';

  @override
  String get newerFile =>
      'È stato creato da una versione più recente del programma. Aggiorna Labra e riprova.';

  @override
  String notYet(String program) {
    return 'Questo è un file di $program. Labra aprirà questi file in una versione successiva.';
  }

  @override
  String get pdfNotYet =>
      'Labra aprirà gli schemi in PDF in una versione successiva.';

  @override
  String useOxs(String program) {
    return 'Questo è un file di $program, e nessuno ha pubblicato come leggerlo. Salva lo schema come OXS in quel programma e apri quel file qui.';
  }

  @override
  String get cstitchFile =>
      'Questo è un progetto di Cstitch. Contiene la foto e i passaggi, ma non lo schema finito. Aprilo in Bizzilla e salvalo lì.';

  @override
  String get pictureFile =>
      'Questa è un’immagine. A Labra serve il file di uno schema.';

  @override
  String get chooseChart => 'Quale schema?';

  @override
  String chartNumber(int number) {
    return 'Schema $number';
  }

  @override
  String get notEverything => 'Controlla questo schema';

  @override
  String problemUnknownStitch(int count, String countText, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countText punti di un tipo che Labra non può mostrare ($name)',
      one: '$countText punto di un tipo che Labra non può mostrare ($name)',
    );
    return '$_temp0';
  }

  @override
  String problemOutside(int count, String countText) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countText punti fuori dallo schema',
      one: '$countText punto fuori dallo schema',
    );
    return '$_temp0';
  }

  @override
  String problemUnknownColor(int count, String countText) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countText punti senza un colore conosciuto',
      one: '$countText punto senza un colore conosciuto',
    );
    return '$_temp0';
  }

  @override
  String problemTwice(int count, String countText) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countText quadretti con due punti interi. Labra mostra l’ultimo',
      one: '$countText quadretto con due punti interi. Labra mostra l’ultimo',
    );
    return '$_temp0';
  }

  @override
  String problemUnclear(int count, String countText) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$countText quadretti con due colori. Il file non dice se sono due punti ¾, oppure un ¾ e un ¼. Labra mostra due ¾',
      one:
          '$countText quadretto con due colori. Il file non dice se sono due punti ¾, oppure un ¾ e un ¼. Labra mostra due ¾',
    );
    return '$_temp0';
  }

  @override
  String get problemOther => 'Testi o immagini nel file che Labra non mostra';

  @override
  String get ownSymbols =>
      'Questo file non contiene i suoi simboli, quindi li ha scelti Labra. Possono essere diversi da quelli del tuo schema stampato.';

  @override
  String chartLabel(int width, int height) {
    return 'Schema, $width per $height quadretti';
  }

  @override
  String get overview => 'Panoramica';

  @override
  String get threads => 'Filati';

  @override
  String threadCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count colori',
      one: '$count colore',
    );
    return '$_temp0';
  }

  @override
  String get findThread => 'Cerca un numero o un nome';

  @override
  String get noThreadFound => 'Nessun filato ha questo numero o nome.';

  @override
  String unnamedColor(int number) {
    return 'Colore $number';
  }

  @override
  String strands(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count capi',
      one: '$count capo',
    );
    return '$_temp0';
  }

  @override
  String get fullStitches => 'interi';

  @override
  String get partStitches => 'parziali';

  @override
  String get backstitches => 'punto scritto';

  @override
  String get ornaments => 'nodini e perline';

  @override
  String backstitchLength(String length) {
    return '$length quadretti di punto scritto';
  }

  @override
  String get allDone => 'Tutto fatto';

  @override
  String leftOf(String left, String all) {
    return 'ne restano $left su $all';
  }

  @override
  String get layerEverything => 'Tutto';

  @override
  String get layerCrosses => 'Solo crocette';

  @override
  String get layerLines => 'Solo punto scritto';

  @override
  String get layerLinesOver => 'Punto scritto su crocette sbiadite';

  @override
  String get view => 'Vista';

  @override
  String get squares => 'Quadretti';

  @override
  String get colorsAndSymbols => 'Colori e simboli';

  @override
  String get symbolsOnly => 'Simboli';

  @override
  String get colorsOnly => 'Colori';

  @override
  String get highlighting => 'Evidenziazione';

  @override
  String get highlightColor => 'Colore per evidenziare';

  @override
  String highlightColorNumber(int number) {
    return 'Colore per evidenziare $number';
  }

  @override
  String get otherStitches => 'Altri punti';

  @override
  String get restFaded => 'Sbiaditi';

  @override
  String get restGray => 'Grigi';

  @override
  String get restHidden => 'Nascosti';

  @override
  String get fading => 'Quanto sbiaditi';

  @override
  String get onlyLeft => 'Evidenzia solo ciò che resta da ricamare';

  @override
  String get backstitchColors => 'Colori del punto scritto';

  @override
  String get linesThread => 'Filato';

  @override
  String get linesFile => 'Dal file';

  @override
  String get linesBright => 'Vivaci';

  @override
  String get alsoShow => 'Mostra anche';

  @override
  String get showParts => 'Punti parziali';

  @override
  String get showOrnaments => 'Nodini e perline';

  @override
  String get showCenter => 'Linee del centro';

  @override
  String get highlight => 'Evidenzia';

  @override
  String get stopHighlighting => 'Non evidenziare più';

  @override
  String highlightedLeft(String all, String here) {
    return '$all da fare · $here sullo schermo';
  }

  @override
  String highlightedAll(String all, String here) {
    return '$all nello schema · $here sullo schermo';
  }

  @override
  String get notInView => 'Niente da evidenziare in questa vista';

  @override
  String get next => 'Prossimo';

  @override
  String get nextHint =>
      'Vai al punto più vicino di questo colore che non è sullo schermo';

  @override
  String get allOnScreen =>
      'Tutti i punti di questo colore sono sullo schermo.';

  @override
  String get wholeThread => 'Tutti i simboli di questo filato';

  @override
  String place(int column, int row) {
    return 'Colonna $column, riga $row';
  }

  @override
  String get emptySquare => 'Niente da ricamare qui';

  @override
  String get stitchFull => 'Punto intero';

  @override
  String get stitchHalf => 'Mezzo punto';

  @override
  String get stitchQuarter => 'Punto ¼';

  @override
  String get stitchThreeQuarter => 'Punto ¾';

  @override
  String get stitchPetite => 'Punto petite';

  @override
  String get stitchBack => 'Punto scritto';

  @override
  String get stitchStraight => 'Punto lanciato';

  @override
  String get stitchKnot => 'Nodino';

  @override
  String get stitchBead => 'Perlina';

  @override
  String get stitchSequin => 'Paillette';

  @override
  String get stitchButton => 'Bottone';

  @override
  String get goTo => 'Vai a un quadretto';

  @override
  String get column => 'Colonna';

  @override
  String get row => 'Riga';

  @override
  String get go => 'Vai';

  @override
  String outOfRange(int last) {
    return 'Da 1 a $last';
  }

  @override
  String get showAll => 'Mostra tutto lo schema';

  @override
  String get zoomIn => 'Ingrandisci';

  @override
  String get zoomOut => 'Riduci';
}
