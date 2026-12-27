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
      'Questa è una versione iniziale. Apre gli schemi di Bizzilla, Pattern Maker, PCStitch e FlossCross, i file OXS e gli schemi in PDF.';

  @override
  String get about => 'Informazioni su Labra';

  @override
  String get aboutText =>
      'Labra significa ago in maltese. L’app è software libero, distribuito con la GNU General Public License, versione 3 o successiva. Non ha alcuna garanzia.';

  @override
  String get website => 'Sito web';

  @override
  String get reportProblem => 'Segnala un problema';

  @override
  String get privacyPolicy => 'Informativa sulla privacy';

  @override
  String get sourceCode => 'Codice sorgente';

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
  String someOwnSymbols(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Labra non ha trovato i simboli di $count colori, quindi ne ha scelti alcuni.',
      one:
          'Labra non ha trovato il simbolo di $count colore, quindi ne ha scelto uno.',
    );
    return '$_temp0 Lo schema stampato può essere diverso.';
  }

  @override
  String get readingPdf => 'Lettura del PDF…';

  @override
  String get readingPdfLong => 'Per uno schema grande può volerci un po’.';

  @override
  String get damagedPdf =>
      'Questo PDF è danneggiato, oppure è fatto in un modo che Labra non può leggere. Copialo o scaricalo di nuovo.';

  @override
  String get pdfPassword => 'Questo PDF ha una password';

  @override
  String get password => 'Password';

  @override
  String get wrongPassword => 'Questa non è la password giusta.';

  @override
  String get showPassword => 'Mostra la password';

  @override
  String get hidePassword => 'Nascondi la password';

  @override
  String get open => 'Apri';

  @override
  String get noChartFound => 'Nessuno schema trovato';

  @override
  String get noChartFoundText =>
      'Labra non ha trovato da sola uno schema in questo PDF. Se c’è, puoi mostrarle dov’è. Funziona con immagini nitide, ma non ancora con scansioni o foto di fogli.';

  @override
  String get showChart => 'Mostra lo schema';

  @override
  String get showChartHint =>
      'Sposta gli angoli sul bordo esterno dei quadretti, senza i numeri intorno.';

  @override
  String get chartOnPage => 'Una parte dello schema è in questa pagina';

  @override
  String get squaresAcross => 'Colonne';

  @override
  String get squaresDown => 'Righe';

  @override
  String get firstColumn => 'Prima colonna';

  @override
  String get firstRow => 'Prima riga';

  @override
  String get firstSquareHint =>
      'Se lo schema occupa più pagine, mostralo in ognuna. La prima colonna e la prima riga dicono dove va la pagina: dopo una pagina con le colonne da 1 a 60, la successiva inizia dalla colonna 61.';

  @override
  String get cantCountSquares =>
      'Labra non riesce a contare i quadretti qui. Sposta gli angoli o scrivi i numeri.';

  @override
  String get readChart => 'Leggi lo schema';

  @override
  String get noStitchesThere =>
      'Labra non ha trovato punti lì. Controlla gli angoli e i numeri.';

  @override
  String pageNumber(int page, int all) {
    return 'Pagina $page di $all';
  }

  @override
  String get previousPage => 'Pagina precedente';

  @override
  String get nextPage => 'Pagina successiva';

  @override
  String get seePdf => 'Guarda il PDF';

  @override
  String get chartWrong => 'Lo schema non è giusto';

  @override
  String get checkThis => 'Da controllare';

  @override
  String get pdfNote =>
      'Un PDF dice solo che cosa è disegnato e dove. Il resto lo ha dedotto Labra, quindi confronta alcuni punti con il tuo schema prima di iniziare. Potrai correggere singoli punti anche dopo.';

  @override
  String get tapToCorrect => 'Tocca una riga per correggerla.';

  @override
  String symbolsWithoutThread(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count simboli o colori non hanno ancora un filato. Toccali qui sotto per scegliere',
      one:
          '$count simbolo o colore non ha ancora un filato. Toccalo qui sotto per sceglierne uno',
    );
    return '$_temp0';
  }

  @override
  String linesWithoutThread(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count tipi di punto scritto non hanno ancora un filato. Toccali qui sotto per scegliere',
      one:
          '$count tipo di punto scritto non ha ancora un filato. Toccalo qui sotto per sceglierne uno',
    );
    return '$_temp0';
  }

  @override
  String threadsNotOnChart(String names) {
    return 'Nell’elenco dei filati del PDF, ma non trovati sullo schema: $names. Potrebbero mancare dei punti';
  }

  @override
  String problemUnclearSquare(int count, String countText) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$countText quadretti che si possono leggere in due modi. Labra ne mostra uno',
      one:
          '$countText quadretto che si può leggere in due modi. Labra ne mostra uno',
    );
    return '$_temp0';
  }

  @override
  String guessedThreads(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count filati sono stati scelti solo in base al colore. Sono segnati qui sotto',
      one:
          '$count filato è stato scelto solo in base al colore. È segnato qui sotto',
    );
    return '$_temp0';
  }

  @override
  String countsMatch(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Tutti i $count numeri di punti nell’elenco dei filati del PDF sono uguali a quelli qui.',
      one: 'Il numero di punti nell’elenco dei filati del PDF è uguale a quello qui.',
    );
    return '$_temp0';
  }

  @override
  String countsDiffer(int count, int all) {
    return '$count su $all numeri di punti nell’elenco dei filati del PDF sono diversi qui. Sono segnati qui sotto';
  }

  @override
  String listSays(String number) {
    return 'L’elenco del PDF dice $number';
  }

  @override
  String get chosenByColor => 'Scelto in base al colore. Controlla';

  @override
  String get noThreadYet => 'Ancora nessun filato';

  @override
  String get halvesNote =>
      'Il PDF non dice in che direzione vanno i mezzi punti. Labra li mostra tutti così: /';

  @override
  String cornerQuestion(int count, String countText) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$countText simboli sono in un solo angolo di un quadretto. Sono punti ¾ o ¼?',
      one:
          '$countText simbolo è in un solo angolo di un quadretto. È un punto ¾ o ¼?',
    );
    return '$_temp0';
  }

  @override
  String get chooseThread => 'Scegli il filato';

  @override
  String get whatIsIt => 'Che cos’è?';

  @override
  String get crossOrPart => 'Punto croce o parziale';

  @override
  String get notAStitch => 'Non è un punto';

  @override
  String get inPdfList => 'Nell’elenco dei filati del PDF';

  @override
  String get similarThreads => 'I più simili al suo colore';

  @override
  String get allThreads => 'Filati DMC, Anchor, Madeira e Cosmo';

  @override
  String useAsTyped(String text) {
    return 'Usa “$text”';
  }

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
  String get allDone => 'tutti fatti';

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

  @override
  String amountLeft(String left) {
    return '$left da fare';
  }

  @override
  String get orderPattern => 'Come nello schema';

  @override
  String get orderNumber => 'Per numero';

  @override
  String get orderMostLeft => 'Più punti da fare';

  @override
  String get orderNearlyDone => 'Quasi finiti';

  @override
  String get sortThreads => 'Ordina i filati';

  @override
  String aboutThread(String thread) {
    return 'Dettagli di $thread';
  }

  @override
  String aboutSkeins(String number) {
    return 'circa $number matassine';
  }

  @override
  String lessSkeins(String number) {
    return 'meno di $number matassine';
  }

  @override
  String needsOf(String thread, String amount) {
    return '$thread in tutto lo schema: $amount';
  }

  @override
  String get whichThread => 'Quale filato?';

  @override
  String replaceTitle(String thread) {
    return 'Al posto di $thread';
  }

  @override
  String get replace => 'Usa un altro filato';

  @override
  String originalThread(String thread) {
    return 'Lo schema dice $thread.';
  }

  @override
  String get originalNone => 'Lo schema non indica nessun filato qui.';

  @override
  String get restoreThread => 'Torna a quello dello schema';

  @override
  String get whatToBuy => 'Cosa comprare';

  @override
  String get stitchesPerInch => 'Punti per pollice';

  @override
  String get asInPattern => 'Da schema';

  @override
  String get countHint =>
      'Per l’Aida è il suo numero di “count”. Per il lino su due fili è la metà: 14 per una tela da 28.';

  @override
  String get onlyForLeft => 'Solo per i punti ancora da fare';

  @override
  String get nothingToBuy => 'Non serve altro';

  @override
  String needsTotal(String threads, String skeins) {
    return '$threads, $skeins';
  }

  @override
  String threadsNeeded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count filati',
      one: '$count filato',
    );
    return '$_temp0';
  }

  @override
  String skeinCount(int count, String countText) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countText matassine',
      one: '$countText matassina',
    );
    return '$_temp0';
  }

  @override
  String beadCount(int count, String countText) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countText pezzi',
      one: '$countText pezzo',
    );
    return '$_temp0';
  }

  @override
  String get copyList => 'Copia l’elenco';

  @override
  String get listCopied =>
      'L’elenco è copiato. Puoi incollarlo in un messaggio o in una nota.';

  @override
  String get needsNote =>
      'È una stima, con un po’ di filo in più per iniziare, finire e passare da un punto all’altro. Conta matassine da 8 metri, e da 10 per Madeira. Se il numero è vicino alla prossima matassina intera, comprane una in più.';

  @override
  String get progressTitle => 'Avanzamento';

  @override
  String get today => 'Oggi';

  @override
  String get stitchesLeft => 'Da fare';

  @override
  String get expectedEnd => 'Fine prevista';

  @override
  String get allFinished => 'È tutto fatto';

  @override
  String atThisPace(int count, String countText) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Se continui con circa $countText punti al giorno, come nelle ultime quattro settimane',
      one:
          'Se continui con circa $countText punto al giorno, come nelle ultime quattro settimane',
    );
    return '$_temp0';
  }

  @override
  String get notKnownYet => 'Non si sa ancora';

  @override
  String get needsDays =>
      'Labra ha bisogno di almeno tre giorni con punti nelle ultime quattro settimane.';

  @override
  String get byKind => 'Per tipo di punto';

  @override
  String get backstitchSteps => 'Punto scritto';

  @override
  String doneOfAll(String done, String all) {
    return '$done di $all';
  }

  @override
  String get stitchesPerDay => 'Punti al giorno';

  @override
  String inThisMonth(String stitches) {
    return '$stitches in questo mese';
  }

  @override
  String withoutDay(int count, String countText) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countText punti sono stati fatti prima e non hanno un giorno.',
      one: '$countText punto è stato fatto prima e non ha un giorno.',
    );
    return '$_temp0';
  }

  @override
  String get stitchedEarlier => 'Fatti prima';

  @override
  String get earlierText =>
      'Li hai ricamati prima, e quel giorno li hai solo segnati? Allora scegli “Fatti prima”. Restano fatti, ma non contano più per quel giorno né per il tuo ritmo. Non si può annullare.';

  @override
  String get moreForProject => 'Altro per questo progetto';

  @override
  String get correctChart => 'Correggi lo schema';

  @override
  String get cameCloser => 'Era troppo piccolo per toccarlo. Tocca di nuovo.';

  @override
  String get inThisChart => 'In questo schema';

  @override
  String get removeStitch => 'Togli un punto';

  @override
  String get hintCross => 'Tocca un quadretto. Trascinando sposti lo schema.';

  @override
  String get hintCorner =>
      'Tocca nel quadretto, vicino all’angolo che il punto riempie.';

  @override
  String get hintHalf =>
      'Tocca nel quadretto, vicino a un angolo dove il punto inizia o finisce.';

  @override
  String get hintLineStart =>
      'Tocca l’angolo di un quadretto dove inizia la linea.';

  @override
  String get hintLineEnd =>
      'Tocca l’angolo dove finisce. Per iniziare altrove, tocca il pallino.';

  @override
  String get hintKnot =>
      'Tocca il centro, un lato o un angolo di un quadretto.';

  @override
  String get hintErase =>
      'Tocca ciò che non ci va. Di una linea, toglie un passo.';

  @override
  String get status => 'Stato';

  @override
  String get statusPlanned => 'Da iniziare';

  @override
  String get statusActive => 'In corso';

  @override
  String get statusPaused => 'In pausa';

  @override
  String get statusFinished => 'Finito';

  @override
  String get nothingLeft => 'Tutto fatto';

  @override
  String lastMarked(String when) {
    return 'ultimo punto segnato $when';
  }

  @override
  String get whichCopy => 'Quale vuoi usare?';

  @override
  String whichCopyText(String title) {
    return '“$title” è già su questo dispositivo, con altri punti segnati.';
  }

  @override
  String get copyHere => 'Quello su questo dispositivo';

  @override
  String get copyHereNewer => 'Quello su questo dispositivo (più recente)';

  @override
  String get copyThere => 'La copia che stai aprendo';

  @override
  String get copyThereNewer => 'La copia che stai aprendo (più recente)';

  @override
  String get copyReplaces => 'Prende il posto di quello su questo dispositivo.';

  @override
  String get keepBoth => 'Tieni entrambi';

  @override
  String get keepBothText => 'La copia diventa un secondo progetto.';

  @override
  String get cantReadFile =>
      'Labra non è riuscita a leggere questo file. Se è online o in un’altra app, prima salvalo su questo dispositivo, poi aprilo da lì.';

  @override
  String get help => 'Aiuto';

  @override
  String get trySample => 'Apri lo schema di prova';

  @override
  String get sampleTitle => 'Luzzu, per fare pratica';

  @override
  String get sampleHint =>
      'Il modo più facile per imparare è lo schema di prova: un piccolo luzzu, una barca da pesca di Malta. Ha tutti i tipi di punto, e puoi segnare quello che vuoi.';

  @override
  String get saveOxs => 'Salva come OXS';

  @override
  String get saveOxsText =>
      'Molti programmi per il punto croce aprono i file OXS. Questi non hanno fili parcheggiati, errori, giorni o simboli. Per portare questo progetto su un altro dispositivo, salva invece una copia.';

  @override
  String get oxsWithProgress => 'Con quello che è fatto';

  @override
  String get oxsOnlyChart => 'Solo lo schema';

  @override
  String get oxsSaved => 'Il file OXS è salvato.';

  @override
  String get darkFabric => 'Tela scura, per la sera';

  @override
  String get pairs => 'Quadretti con due colori';

  @override
  String get pairsText =>
      'Il file non dice come ricamarli. Questo li cambia tutti insieme. I tuoi segni restano.';

  @override
  String get pairsSame => '¾ e ¾';

  @override
  String get pairsDark => 'Più scuro ¾, più chiaro ¼';

  @override
  String get pairsLight => 'Più chiaro ¾, più scuro ¼';

  @override
  String get buttonSide => 'Pulsanti accanto allo schema';

  @override
  String get sideLeft => 'A sinistra';

  @override
  String get sideRight => 'A destra';

  @override
  String linesLeft(String length, String skeins) {
    return 'Ancora $length quadretti di lunghezza, $skeins di filo';
  }

  @override
  String get helpOpen => 'Aprire uno schema';

  @override
  String get helpOpenText =>
      'Labra apre i file di Bizzilla, Pattern Maker (.xsd), PCStitch (.pat) e FlossCross, i file OXS di molti altri programmi e gli schemi in PDF.\nScegli “Apri uno schema”. Su telefono e tablet puoi anche condividere un file da un’altra app con Labra. Sul computer puoi trascinarlo nella finestra.\nPrima di iniziare, Labra mostra che cosa ha trovato e che cosa ha tralasciato. Con un PDF, confronta alcuni punti con il tuo schema.\nSe un file non si apre, cerca lo schema in OXS o PDF. Molti programmi possono salvarne uno.';

  @override
  String get helpMove => 'Orientarsi nello schema';

  @override
  String get helpMoveText =>
      'Sposta lo schema con un dito e ingrandiscilo con due. Mentre segni i punti, anche due dita lo spostano.\nCon il mouse, trascinalo, e ingrandisci con la rotella.\nTocca la piccola panoramica per andare in un’altra parte. “Vai a un quadretto” ti porta a una colonna e a una riga.\nTocca un quadretto con lo strumento “Sposta” per vedere la sua riga e la sua colonna, e tutti i suoi punti.\nLabra ricorda dov’eri in ogni progetto.';

  @override
  String get helpMark => 'Segnare quello che è fatto';

  @override
  String get helpMarkText =>
      'Scegli “Segna i punti” e tocca un punto, o trascina il dito su più punti. Se inizi da un punto fatto, il segno viene tolto.\n“Rettangolo o blocco 10 × 10” segna un’area intera. “Punti collegati” sceglie tutti i punti di un colore che si toccano.\nMentre un colore è evidenziato, si segna solo quel colore.\n“Proteggi i punti fatti” evita di togliere i segni per sbaglio.\nPuoi annullare tutto, anche un altro giorno.';

  @override
  String get helpColor => 'Evidenziare un colore';

  @override
  String get helpColorText =>
      'Tocca un colore nell’elenco dei fili, o tieni premuto un punto sullo schema. Tutti i suoi punti si illuminano, e il resto sbiadisce.\n“Prossimo” va al più vicino che non è sullo schermo.\nIn “Vista” puoi scegliere il colore per evidenziare, quanto sbiadisce il resto, e se si illuminano anche i punti fatti.';

  @override
  String get helpLines => 'Punto scritto e perline da soli';

  @override
  String get helpLinesText =>
      'La fila di piccole figure cambia la vista: tutto, solo croci, solo punto scritto, o punto scritto sopra le croci sbiadite. Uno schema con perline ne ha altre due.\nIn ogni vista puoi segnare solo quello a cui serve, così non segni una croce per sbaglio.\nTocca una linea per segnarla tutta, o trascina il dito lungo la linea per segnarne solo una parte.\nSe le linee scure si vedono male sulle croci scure, in “Vista” scegli “Vivaci” per i colori del punto scritto.';

  @override
  String get helpPairs => 'Due punti in un quadretto';

  @override
  String get helpPairsText =>
      'Due punti ¾ nello stesso quadretto sono due punti per Labra. Ognuno ha il suo colore e il suo segno.\nTocca il lato del quadretto dove sta il tuo punto. Se il quadretto è piccolo, Labra lo mostra più grande e chiede quale intendi.\nCon un colore evidenziato, un tocco vale sempre per il punto di quel colore.\nAlcuni file non dicono se due colori sono ¾ e ¾, oppure ¾ e ¼. In quel caso c’è una scelta in “Vista”.';

  @override
  String get helpPark => 'Fili parcheggiati ed errori';

  @override
  String get helpParkText =>
      'Con “Parcheggia un filo”, tocca il quadretto dove aspetta il filo, vicino al suo angolo. Quando segni quel punto come fatto, il filo non è più parcheggiato.\nCon “Errore da disfare”, tocca quello che è sbagliato.\n“Fili parcheggiati ed errori” in alto li elenca tutti. Tocca una voce per andarci.';

  @override
  String get helpBuy => 'Fili e cosa comprare';

  @override
  String get helpBuyText =>
      'L’elenco dei fili mostra quanti punti restano per ogni colore. Il pulsante accanto a un filo dice di più, per esempio quanto ne serve. Lì puoi anche usarne un altro al suo posto.\n“Cosa comprare” è nel menu in alto a destra. Conta le matassine per la tua tela e il tuo numero di capi. È una stima, con un po’ di filo in più.';

  @override
  String get helpProgress => 'Avanzamento';

  @override
  String get helpProgressText =>
      'Tocca il nome del progetto in alto per vedere a che punto sei, che cosa hai fatto ogni giorno e quando potresti finire.\nSe segni punti che hai fatto molto tempo fa, tocca quel giorno nel calendario e scegli “Fatti prima”. Così non contano per il tuo ritmo.';

  @override
  String get helpCorrect => 'Correggere lo schema';

  @override
  String get helpCorrectText =>
      'Se qualcosa non è stato letto bene, scegli “Correggi lo schema” nel menu in alto a destra. Puoi aggiungere o togliere singoli punti, linee, nodini e perline. Tutto quello che hai segnato resta.';

  @override
  String get helpView => 'L’aspetto dello schema';

  @override
  String get helpViewText =>
      'In “Vista” puoi scegliere colori, simboli o entrambi, l’aspetto dei punti fatti, e la tela scura per la sera.\nPuoi anche mettere i pulsanti a sinistra o a destra, per la mano libera.';

  @override
  String get helpSave => 'Salvare e spostare i progetti';

  @override
  String get helpSaveText =>
      'Labra salva ogni segno da sola, solo su questo dispositivo.\n“Salva una copia” nel menu di un progetto crea un solo file con tutto dentro. Tienilo in un posto sicuro, o aprilo con Labra su un altro dispositivo. Se lì c’è già il progetto, scegli con quale continuare.\n“Salva come OXS” serve per altri programmi per il punto croce.\nSe togli Labra da questo dispositivo, i tuoi progetti possono andare persi. Prima salva una copia.';

  @override
  String get helpAccess => 'Con un lettore di schermo';

  @override
  String get helpAccessText =>
      'Lo schema è una sola grande immagine. Usa “Vai a un quadretto” con una colonna e una riga. Un riquadro dice poi quali punti ci sono, e ha un pulsante per segnare ognuno.\nL’elenco dei fili dice quanti punti restano per ogni colore.';

  @override
  String get helpKeys => 'Scorciatoie da tastiera';

  @override
  String get keysArrows => 'Frecce';

  @override
  String get keysShiftArrows => 'Maiusc+frecce';

  @override
  String get keysSpace => 'Spazio';

  @override
  String get keyOpen => 'Apri uno schema, dall’elenco dei progetti';

  @override
  String get keyArrows => 'Sposta lo schema';

  @override
  String get keyZoom => 'Ingrandisci, riduci, schema intero';

  @override
  String get keyShiftArrows => 'Scegli un quadretto, e passa da uno all’altro';

  @override
  String get keySpace =>
      'Segna il quadretto o i punti scelti, secondo lo strumento';

  @override
  String get keyMark => 'Passa da spostare a segnare, e viceversa';

  @override
  String get keyViews => 'Viste: tutto, croci, punto scritto, perline';

  @override
  String get keyHighlight =>
      'Evidenzia il colore del quadretto scelto, o smetti';

  @override
  String get keyNext => 'Prossimo punto evidenziato';

  @override
  String get keyEscape => 'Lascia quello che è scelto o evidenziato';

  @override
  String get keyCorrect => 'Strumenti, mentre correggi lo schema';
}
