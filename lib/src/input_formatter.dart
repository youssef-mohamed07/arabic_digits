import 'package:flutter/services.dart';

import 'digits.dart';

/// Lets a number field accept the digits of an Arabic or Persian keyboard.
///
/// `FilteringTextInputFormatter.digitsOnly` allows only `0-9`, so a user whose
/// keyboard types `٠١٢` sees nothing happen. This formatter accepts all three
/// digit sets and writes them as [output], which is Western by default, so the
/// controller always holds text that `int.parse` and your API understand.
///
/// ```dart
/// TextField(
///   keyboardType: TextInputType.phone,
///   inputFormatters: [ArabicDigitsInputFormatter()],
/// )
/// ```
///
/// The caret stays where the user left it, in the middle of the text too, and
/// leading zeros are kept, which phone numbers and one-time codes need.
class ArabicDigitsInputFormatter extends TextInputFormatter {
  /// Whole digits only: phone numbers, one-time codes, quantities.
  ArabicDigitsInputFormatter({this.output = DigitSet.western})
    : allowDecimal = false,
      allowNegative = false,
      decimalDigits = null;

  /// Prices and measurements, with one decimal separator.
  ///
  /// The separator can be typed as `٫`, `.`, `,` or `،`. An edit that would
  /// break the number, such as a second separator or more than [decimalDigits]
  /// digits after it, is ignored.
  ArabicDigitsInputFormatter.decimal({
    this.output = DigitSet.western,
    this.decimalDigits,
    this.allowNegative = false,
  }) : assert(decimalDigits == null || decimalDigits > 0),
       allowDecimal = true;

  /// The digits written to the field.
  final DigitSet output;

  /// Whether the field takes a decimal separator.
  final bool allowDecimal;

  /// Whether the field takes a minus sign at the start.
  final bool allowNegative;

  /// The most digits allowed after the decimal separator, or null for no limit.
  final int? decimalDigits;

  static const _commas = {0x2C, 0x060C, 0x066C};
  static const _points = {0x2E, 0x066B};
  static const _minuses = {0x2D, 0x2212};
  static final _groupedByComma = RegExp(r'^\d{1,3}(,\d{3})+(\.\d*)?$');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final source = newValue.text;
    final comma = allowDecimal ? _readCommas(oldValue.text, source) : null;
    if (allowDecimal && comma == null) return oldValue;

    final out = StringBuffer();
    // offsets[i] is where the caret lands when it was before source[i].
    final offsets = List<int>.filled(source.length + 1, 0);
    var separators = 0;
    var fraction = 0;

    for (var i = 0; i < source.length; i++) {
      offsets[i] = out.length;
      final unit = source.codeUnitAt(i);
      final value = digitValue(unit);
      if (value != null) {
        out.write(output.digit(value));
        if (separators > 0) fraction++;
      } else if (allowDecimal &&
          (_points.contains(unit) ||
              (comma == _Comma.decimal && _commas.contains(unit)))) {
        out.write(output.decimalSeparator);
        separators++;
      } else if (allowNegative && out.isEmpty && _minuses.contains(unit)) {
        out.write('-');
      }
    }
    offsets[source.length] = out.length;

    final limit = decimalDigits;
    if (separators > 1 || (limit != null && fraction > limit)) return oldValue;

    final text = out.toString();
    if (text == source) return newValue;
    return TextEditingValue(
      text: text,
      selection: _moved(newValue.selection, offsets),
    );
  }

  /// What the commas of [after] mean, or null when they cannot be read safely.
  ///
  /// A comma typed on its own is a decimal separator. In pasted text, commas
  /// separate thousands when they sit where thousands do. `1.234,50` could
  /// lose its value if a comma were dropped, so it is refused.
  static _Comma? _readCommas(String before, String after) {
    final plain = String.fromCharCodes([
      for (final unit in toWesternDigits(after).codeUnits)
        if (_commas.contains(unit))
          0x2C
        else if (_points.contains(unit))
          0x2E
        else if (digitValue(unit) != null)
          unit,
    ]);
    if (!plain.contains(',') || _insertedLength(before, after) <= 1) {
      return _Comma.decimal;
    }
    if (_groupedByComma.hasMatch(plain)) return _Comma.thousands;
    return plain.contains('.') ? null : _Comma.decimal;
  }

  /// How many characters this edit put into [before] to make [after].
  static int _insertedLength(String before, String after) {
    final shorter = before.length < after.length ? before.length : after.length;
    var start = 0;
    while (start < shorter && before[start] == after[start]) {
      start++;
    }
    var end = 0;
    while (end < shorter - start &&
        before[before.length - 1 - end] == after[after.length - 1 - end]) {
      end++;
    }
    return after.length - start - end;
  }

  static TextSelection _moved(TextSelection selection, List<int> offsets) {
    if (!selection.isValid) {
      return TextSelection.collapsed(offset: offsets.last);
    }
    return selection.copyWith(
      baseOffset: offsets[selection.baseOffset],
      extentOffset: offsets[selection.extentOffset],
    );
  }
}

enum _Comma { decimal, thousands }
