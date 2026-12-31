import 'digits.dart';

final _invisible = RegExp('[\u200E\u200F\u061C\u2066-\u2069\u202A-\u202E]');
final _grouping = RegExp('[,\u066C\u060C]');
final _spaces = RegExp('[\\s\u00A0\u202F]');
final _minus = RegExp('^[\u2212\u2013]');
final _grouped = RegExp(r'^-?\d{1,3}(,\d{3})+(\.\d+)?$');
final _plain = RegExp(r'^-?(\d+(\.\d*)?|\.\d+)$');

/// Reads a number written with any digit set, or returns null.
///
/// Accepts `٫` or `.` as the decimal separator and `٬`, `,` or `،` between
/// thousands, and ignores the invisible direction marks that come along when a
/// number is copied out of Arabic text.
///
/// A thousands separator in the wrong place gives null, not a guess: `1,5` may
/// mean one and a half or fifteen, and a price field should not choose.
num? tryParseNumber(String text) {
  final value = toWesternDigits(text.replaceAll(_invisible, '').trim())
      .replaceAll('\u066B', '.')
      .replaceAll(_grouping, ',')
      .replaceFirst(_minus, '-')
      .replaceAllMapped(
        RegExp('(\\d)[\\s\u00A0\u202F](?=\\d{3}(\\D|\$))'),
        (match) => '${match[1]},',
      );
  if (_spaces.hasMatch(value)) return null;
  if (_grouped.hasMatch(value)) return num.tryParse(value.replaceAll(',', ''));
  if (_plain.hasMatch(value)) return num.tryParse(value);
  return null;
}
