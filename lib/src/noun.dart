import 'digits.dart';

/// The Unicode CLDR plural categories, as Arabic uses them.
enum ArabicPlural {
  /// Exactly 0.
  zero,

  /// Exactly 1.
  one,

  /// Exactly 2: the dual.
  two,

  /// 3 to 10, and any number ending in 03 to 10, such as 103.
  few,

  /// 11 to 99, and any number ending in 11 to 99, such as 111.
  many,

  /// The rest: 100, 101, 102, 200, 1000 and so on.
  other;

  /// The category of [count]. The sign is ignored.
  factory ArabicPlural.of(int count) {
    final n = count.abs();
    if (n == 0) return zero;
    if (n == 1) return one;
    if (n == 2) return two;
    final rest = n % 100;
    if (rest >= 3 && rest <= 10) return few;
    if (rest >= 11) return many;
    return other;
  }
}

/// An Arabic noun with the forms it takes after a number.
///
/// ```dart
/// const book = ArabicNoun(
///   singular: 'كتاب',
///   dual: 'كتابان',
///   plural: 'كتب',
///   accusative: 'كتابًا',
/// );
///
/// book.count(1);  // كتاب
/// book.count(2);  // كتابان
/// book.count(5);  // 5 كتب
/// book.count(11); // 11 كتابًا
/// ```
///
/// For whole sentences that a translator writes, prefer ICU plurals in ARB
/// files. This class is for short labels and for nouns that come from data.
class ArabicNoun {
  /// Creates a noun from its forms.
  const ArabicNoun({
    required this.singular,
    required this.dual,
    required this.plural,
    String? accusative,
    String? dualOblique,
    this.none,
  }) : accusative = accusative ?? singular,
       dualOblique = dualOblique ?? dual;

  /// The form for one, and after 100, 200 and 1000: كتاب.
  final String singular;

  /// The form for two as a subject: كتابان.
  final String dual;

  /// The form after 3 to 10: كتب.
  final String plural;

  /// The form after 11 to 99: كتابًا. The [singular] when not given.
  final String accusative;

  /// The form for two after a verb or a preposition: كتابين. The [dual] when
  /// not given.
  final String dualOblique;

  /// The text for zero, such as لا توجد كتب. When null, zero reads `0 كتاب`.
  final String? none;

  /// The noun with its number: `5 كتب`.
  ///
  /// One and two are written without a digit, because the word already says
  /// the number. Set [oblique] when the noun follows a verb or a preposition,
  /// as in أضفت كتابين.
  String count(
    int count, {
    DigitSet digits = DigitSet.western,
    bool oblique = false,
  }) {
    final number = convertDigits('$count', to: digits);
    return switch (ArabicPlural.of(count)) {
      ArabicPlural.zero => none ?? '$number $singular',
      ArabicPlural.one when count > 0 => singular,
      ArabicPlural.two when count > 0 => oblique ? dualOblique : dual,
      ArabicPlural.few => '$number $plural',
      ArabicPlural.many => '$number $accusative',
      _ => '$number $singular',
    };
  }
}
