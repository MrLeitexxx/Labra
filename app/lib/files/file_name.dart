/// [title] as the name of a file, without what no system allows in there.
String fileNameFor(String title) =>
    title.replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1f]'), '-').trim();
