import 'package:intl/intl.dart';

/// Such as `34.5%` or `15%`. Only says 100% if everything is done, and 0% if nothing
/// is.
String percentOf(String locale, int done, int all) {
  final format = NumberFormat.decimalPercentPattern(
    locale: locale,
    decimalDigits: 1,
  )..minimumFractionDigits = 0;
  if (all == 0) return format.format(0);
  final part = done * 1000 ~/ all / 1000;
  return format.format(done > 0 && part == 0 ? 0.001 : part);
}
