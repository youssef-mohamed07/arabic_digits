/// The three sets of decimal digits an Arabic-script reader may type or read.
enum DigitSet {
  /// `0123456789`, used on the web and across the Maghreb.
  western(0x30, '.'),

  /// `٠١٢٣٤٥٦٧٨٩`, used in Egypt, the Levant and the Gulf.
  arabicIndic(0x660, '\u066B'),

  /// `۰۱۲۳۴۵۶۷۸۹`, used for Persian and Urdu.
  persian(0x6F0, '\u066B');

  const DigitSet(this._zero, this.decimalSeparator);

  final int _zero;

  /// The decimal separator written with these digits: `.` or `٫`.
  final String decimalSeparator;

  /// The character for [value], which must be between 0 and 9.
  String digit(int value) {
    RangeError.checkValueInInterval(value, 0, 9, 'value');
    return String.fromCharCode(_zero + value);
  }
}

/// The value of the digit at [codeUnit] in any [DigitSet], or null when it is
/// not a digit.
int? digitValue(int codeUnit) {
  for (final set in DigitSet.values) {
    final value = codeUnit - set._zero;
    if (value >= 0 && value <= 9) return value;
  }
  return null;
}

/// Rewrites every digit in [text] with the digits of [to].
///
/// Only digits change. Letters, separators and spacing stay as they are, so
/// the result always has the same length as [text].
String convertDigits(String text, {required DigitSet to}) {
  final out = StringBuffer();
  for (final unit in text.codeUnits) {
    final value = digitValue(unit);
    out.writeCharCode(value == null ? unit : to._zero + value);
  }
  return out.toString();
}

/// Shorthand for [convertDigits] to [DigitSet.arabicIndic]: `2026` gives `٢٠٢٦`.
String toArabicDigits(Object value) =>
    convertDigits(value.toString(), to: DigitSet.arabicIndic);

/// Shorthand for [convertDigits] to [DigitSet.western]: `٢٠٢٦` gives `2026`.
String toWesternDigits(String text) =>
    convertDigits(text, to: DigitSet.western);
