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
      'Questa è una versione iniziale. Apre gli schemi di Bizzilla, Pattern Maker, PCStitch e FlossCross, e i file OXS. I PDF arriveranno più avanti.';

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
  String unknownVersion(String program) {
    return 'Questo è un file di $program, in una versione che Labra non conosce. Leggerlo comunque potrebbe dare punti sbagliati. Se hai $program, prova a salvare lo schema in un’altra versione. Se lo schema ha anche un file OXS, apri quello.';
  }

  @override
  String damagedFrom(String program) {
    return 'Questo è un file di $program, ma è danneggiato oppure è fatto in un modo che Labra non conosce. Copialo o scaricalo di nuovo. Se hai $program, aprilo lì e salvalo di nuovo.';
  }

  @override
  String get newerFile =>
      'È stato creato da una versione più recente del programma. Aggiorna Labra e riprova.';

  @override
  String notYet(String program) {
    return 'Questo è un file di $program. Labra aprirà questi file in una versione successiva.';
  }

  @override
  String notYetOxs(String program) {
    return 'Questo è un file di $program. Labra aprirà questi file in una versione successiva. Per ora, salva lo schema come OXS in quel programma e apri quel file qui.';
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
  String get checkChart => 'Controlla lo schema';

  @override
  String chartSize(int width, int height) {
    return '$width × $height quadretti';
  }

  @override
  String get noStitches => 'Nessun punto';

  @override
  String get leftOut => 'Labra ha tralasciato qualcosa';

  @override
  String get goodToKnow => 'Da sapere';

  @override
  String get nothingLeftOut =>
      'In questo file Labra non ha trovato niente che non possa mostrare.';

  @override
  String get compareCounts =>
      'Se il tuo schema ha un elenco dei filati con i numeri, confrontali con questi.';

  @override
  String get startStitching => 'Inizia a ricamare';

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
  String get specialStitches => 'punti speciali';

  @override
  String get curvedLines => 'linee curve';

  @override
  String problemUntested(String program) {
    return 'Labra non è stata provata con file veri di $program. Confronta lo schema con l’originale prima di iniziare.';
  }

  @override
  String problemUntestedOxs(String program) {
    return 'Labra non è stata provata abbastanza con i file di $program. Confronta lo schema con l’originale prima di iniziare. Se qualcosa è sbagliato, salvalo lì come OXS e apri quel file qui.';
  }

  @override
  String get ownSymbols =>
      'Labra non può usare i simboli di questo file, quindi ne ha scelti di suoi. Possono essere diversi da quelli del tuo schema stampato.';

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
  String get knotStitches => 'nodini';

  @override
  String get beadStitches => 'perline';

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
  String get layerBeads => 'Solo perline';

  @override
  String get layerBeadsOver => 'Perline sopra i punti sbiaditi';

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

  @override
  String get toolMove => 'Sposta';

  @override
  String get toolMark => 'Segna i punti';

  @override
  String get toolMarkLocked => 'Segna i punti. Quelli fatti sono protetti';

  @override
  String get toolArea => 'Rettangolo o blocco 10 × 10';

  @override
  String get toolConnected => 'Punti collegati';

  @override
  String get toolPark => 'Parcheggia un filo';

  @override
  String get toolMistake => 'Errore da disfare';

  @override
  String get moreTools => 'Altri strumenti';

  @override
  String get protectDone => 'Proteggi i punti fatti';

  @override
  String get undo => 'Annulla';

  @override
  String get redo => 'Ripeti';

  @override
  String get nothingChosen => 'Niente da segnare qui';

  @override
  String stitchCount(int count, String countText) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countText punti',
      one: '$countText punto',
    );
    return '$_temp0';
  }

  @override
  String doneOf(String count) {
    return '$count fatti';
  }

  @override
  String get crosses => 'Crocette';

  @override
  String get knots => 'Nodini';

  @override
  String get beads => 'Perline';

  @override
  String get markDone => 'Segna come fatti';

  @override
  String get markLeft => 'Non fatti';

  @override
  String get whichStitch => 'Quale punto?';

  @override
  String get whichCorner => 'Dove aspetta il filo?';

  @override
  String get places => 'Fili parcheggiati ed errori';

  @override
  String get parkedThreads => 'Fili parcheggiati';

  @override
  String get noParked =>
      'Scegli “Parcheggia un filo” e tocca il quadretto dove aspetta, vicino all’angolo giusto. Quando segni il punto come fatto, il filo non è più parcheggiato.';

  @override
  String get mistakes => 'Errori da disfare';

  @override
  String get noMistakes =>
      'Scegli “Errore da disfare” e tocca ciò che è sbagliato. Funziona anche in un quadretto vuoto.';

  @override
  String get bareSquare => 'Quadretto vuoto';

  @override
  String get removeParked => 'Non più parcheggiato';

  @override
  String get removeMistake => 'Disfatto';

  @override
  String get stateDone => 'Fatto';

  @override
  String get stateMistake => 'Da disfare';

  @override
  String stateParked(String corner) {
    return 'Parcheggiato $corner';
  }

  @override
  String get cornerTopLeft => 'in alto a sinistra';

  @override
  String get cornerTopRight => 'in alto a destra';

  @override
  String get cornerBottomLeft => 'in basso a sinistra';

  @override
  String get cornerBottomRight => 'in basso a destra';

  @override
  String get doneStitches => 'Punti fatti';

  @override
  String get doneFaded => 'Chiari';

  @override
  String get doneFilled => 'Colore del filato';

  @override
  String get doneCrossed => 'Barrati';

  @override
  String get doneHidden => 'Nascosti';

  @override
  String backstitchLeft(String left, String all) {
    return 'ne restano $left su $all quadretti di punto scritto';
  }

  @override
  String get moreForColor => 'Altro per questo colore';

  @override
  String get markAllDone => 'Segna tutti come fatti';

  @override
  String get markAllLeft => 'Segna tutti come non fatti';

  @override
  String markAllDoneQuestion(int count, String countText, String thread) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Segnare $countText punti di $thread come fatti?',
      one: 'Segnare $countText punto di $thread come fatto?',
    );
    return '$_temp0';
  }

  @override
  String markAllLeftQuestion(int count, String countText, String thread) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Segnare $countText punti di $thread come non fatti?',
      one: 'Segnare $countText punto di $thread come non fatto?',
    );
    return '$_temp0';
  }

  @override
  String get markAllText =>
      'Vale per tutto lo schema, non solo per ciò che è sullo schermo. Puoi annullarlo.';

  @override
  String get nothingToMark => 'Non c’è niente da cambiare.';

  @override
  String get doneLocked => 'I punti fatti sono protetti.';

  @override
  String get allowChanges => 'Non proteggere';

  @override
  String get alreadyDone => 'Questo punto è già fatto.';

  @override
  String get onlyCrosses =>
      'I fili si possono parcheggiare solo nei quadretti con un punto.';

  @override
  String progress(String percent, String left) {
    return '$percent fatto · ne restano $left';
  }

  @override
  String get notSaved =>
      'Non è stato possibile salvare gli ultimi segni. Il dispositivo potrebbe essere pieno. Libera un po’ di spazio e riprova.';

  @override
  String get tryAgain => 'Riprova';

  @override
  String get yourProjects => 'I tuoi progetti';

  @override
  String percentDone(String percent) {
    return '$percent fatto';
  }

  @override
  String lastOpened(String date) {
    return 'aperto l’ultima volta il $date';
  }

  @override
  String options(String title) {
    return 'Opzioni per $title';
  }

  @override
  String get rename => 'Cambia il nome';

  @override
  String get projectName => 'Nome';

  @override
  String get save => 'Salva';

  @override
  String get saveCopy => 'Salva una copia';

  @override
  String get copySaved => 'La copia è salvata, con tutti i tuoi segni.';

  @override
  String get copyFailed => 'Non è stato possibile salvare la copia.';

  @override
  String get delete => 'Elimina';

  @override
  String deleteQuestion(String title) {
    return 'Eliminare “$title”?';
  }

  @override
  String deleteText(String percent) {
    return 'Elimina anche i tuoi segni: è fatto il $percent. Non puoi annullarlo. Per conservarli, salva prima una copia.';
  }

  @override
  String get alreadyStarted => 'Hai già questo schema';

  @override
  String alreadyStartedText(String title, String percent) {
    return 'È nel tuo progetto “$title”, fatto al $percent.';
  }

  @override
  String get continueProject => 'Continua';

  @override
  String get newProject => 'Nuovo progetto';

  @override
  String get cantSaveProject =>
      'Non è stato possibile salvare il progetto. Il dispositivo potrebbe essere pieno.';

  @override
  String get cantOpenProject => 'Impossibile aprire questo progetto';

  @override
  String get inUse => 'È aperto in un’altra finestra di Labra.';

  @override
  String get damagedProject =>
      'Il suo file è danneggiato e non c’è una copia buona. Non è stato eliminato niente.';

  @override
  String restored(String date) {
    return 'Il file del progetto era danneggiato, quindi Labra ha aperto la sua copia del $date. Potrebbero mancare i segni fatti da allora.';
  }

  @override
  String get onlyHighlighted => 'Si segna solo il colore evidenziato.';
}
