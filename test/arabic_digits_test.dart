import 'package:arabic_digits/arabic_digits.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

TextEditingValue at(String marked) {
  // `|` marks the caret.
  final caret = marked.indexOf('|');
  return TextEditingValue(
    text: marked.replaceFirst('|', ''),
    selection: TextSelection.collapsed(offset: caret),
  );
}

String show(TextEditingValue v) =>
    v.text.replaceRange(v.selection.baseOffset, v.selection.baseOffset, '|');

String edit(TextInputFormatter f, String before, String after) =>
    show(f.formatEditUpdate(at(before), at(after)));

void main() {
  group('digits', () {
    test('converts between every pair of sets', () {
      const all = {
        DigitSet.western: '0123456789',
        DigitSet.arabicIndic: '٠١٢٣٤٥٦٧٨٩',
        DigitSet.persian: '۰۱۲۳۴۵۶۷۸۹',
      };
      for (final from in all.values) {
        for (final to in all.entries) {
          expect(convertDigits(from, to: to.key), to.value);
        }
      }
    });

    test('leaves everything else alone', () {
      expect(
        toWesternDigits('طلب رقم ٤٢، شكرًا 👍🏽'),
        'طلب رقم 42، شكرًا 👍🏽',
      );
      expect(toArabicDigits(2026), '٢٠٢٦');
      expect(toArabicDigits(-3.5), '-٣.٥');
      expect(toWesternDigits(''), '');
    });

    test('digitValue covers the edges of each block', () {
      expect(digitValue('/'.codeUnitAt(0)), isNull);
      expect(digitValue(':'.codeUnitAt(0)), isNull);
      expect(digitValue('٠'.codeUnitAt(0)), 0);
      expect(digitValue('٩'.codeUnitAt(0)), 9);
      expect(digitValue('٪'.codeUnitAt(0)), isNull);
      expect(digitValue('۹'.codeUnitAt(0)), 9);
    });

    test('digit rejects values outside 0 to 9', () {
      expect(() => DigitSet.western.digit(10), throwsRangeError);
    });
  });

  group('tryParseNumber', () {
    const good = {
      '42': 42,
      '٤٢': 42,
      '۴۲': 42,
      '٠١٠': 10,
      '٣٫٥': 3.5,
      '3.5': 3.5,
      '.5': .5,
      '5.': 5.0,
      '١٬٢٣٤٬٥٦٧٫٨٩': 1234567.89,
      '1,234.50': 1234.5,
      '١،٢٣٤': 1234,
      '1 234 567': 1234567,
      '\u200F-٧\u200E': -7,
      '\u2212٧': -7,
      ' ٩ ': 9,
    };
    good.forEach((text, value) {
      test('"$text" is $value', () => expect(tryParseNumber(text), value));
    });

    for (final text in [
      '', ' ', '-', '.', 'abc', '١٢ج', '1,5', '1٬5', '12,34', '1.234,50', //
      '1.2.3', '1234,567', '1 2', '--1', '1e5', '0x10', '1,2345',
    ]) {
      test('"$text" is refused', () => expect(tryParseNumber(text), isNull));
    }

    test('whole numbers stay int', () {
      expect(tryParseNumber('١٬٠٠٠'), isA<int>());
    });
  });

  group('ArabicDigitsInputFormatter', () {
    final digits = ArabicDigitsInputFormatter();

    test('accepts all three digit sets as they are typed', () {
      expect(edit(digits, '|', '٠|'), '0|');
      expect(edit(digits, '01|', '01۲|'), '012|');
      expect(edit(digits, '01|', '012|'), '012|');
    });

    test('keeps the caret in the middle of the text', () {
      expect(edit(digits, '01|23', '01٩|23'), '019|23');
      expect(edit(digits, '01|23', '01x|23'), '01|23');
      expect(edit(digits, '0123|', '012|'), '012|');
    });

    test('pasting keeps the digits and drops the rest', () {
      expect(edit(digits, '|', '+٢٠ ١٠٠-١٢٣|'), '20100123|');
      expect(edit(digits, '0|9', '0 ١ ٢ |9'), '012|9');
    });

    test('drops separators and signs', () {
      expect(edit(digits, '1|', '1٫|'), '1|');
      expect(edit(digits, '|', '-|'), '|');
    });

    test('can write Arabic digits', () {
      final f = ArabicDigitsInputFormatter(output: DigitSet.arabicIndic);
      expect(edit(f, '٠|', '٠1|'), '٠١|');
    });

    test('keeps a selected range', () {
      final result = digits.formatEditUpdate(
        TextEditingValue.empty,
        const TextEditingValue(
          text: 'ا١٢٣',
          selection: TextSelection(baseOffset: 1, extentOffset: 3),
        ),
      );
      expect(result.text, '123');
      expect(
        result.selection,
        const TextSelection(baseOffset: 0, extentOffset: 2),
      );
    });

    test('survives a value without a selection', () {
      final result = digits.formatEditUpdate(
        TextEditingValue.empty,
        const TextEditingValue(text: '٤٢'),
      );
      expect(result.text, '42');
      expect(result.selection.baseOffset, 2);
    });

    test('returns untouched text as it came, with its composing range', () {
      const typed = TextEditingValue(
        text: '12',
        selection: TextSelection.collapsed(offset: 2),
        composing: TextRange(start: 0, end: 2),
      );
      expect(
        identical(
          digits.formatEditUpdate(TextEditingValue.empty, typed),
          typed,
        ),
        isTrue,
      );
    });
  });

  group('ArabicDigitsInputFormatter.decimal', () {
    final price = ArabicDigitsInputFormatter.decimal(decimalDigits: 2);

    test('takes any separator an Arabic keyboard types', () {
      for (final separator in ['٫', '.', ',', '،', '٬']) {
        expect(edit(price, '12|', '12$separator|'), '12.|');
      }
    });

    test('ignores a second separator', () {
      expect(edit(price, '1.2|', '1.2٫|'), '1.2|');
      expect(edit(price, '1.2|', '1.2,|'), '1.2|');
      expect(edit(price, '1|.2', '1,|.2'), '1|.2');
    });

    test('ignores digits past the limit', () {
      expect(edit(price, '1.25|', '1.25٥|'), '1.25|');
      expect(edit(price, '1|.25', '1٥|.25'), '15|.25');
    });

    test('reads thousands in pasted text', () {
      expect(edit(price, '|', '١٬٢٣٤٫٥٠|'), '1234.50|');
      expect(edit(price, '|', '1,234.50|'), '1234.50|');
      expect(edit(price, '|', '1,234|'), '1234|');
      expect(edit(price, '|', 'EGP 1,234,567|'), '1234567|');
      expect(edit(price, '|', '12,5|'), '12.5|');
    });

    test('a paste over a selection of the same length is still a paste', () {
      final result = price.formatEditUpdate(
        const TextEditingValue(
          text: '12345',
          selection: TextSelection(baseOffset: 0, extentOffset: 5),
        ),
        at('1,234|'),
      );
      expect(show(result), '1234|');
    });

    test('refuses pasted text it could misread', () {
      expect(edit(price, '7|', '1.234,50|'), '7|');
      expect(edit(price, '7|', '1.2.3|'), '7|');
      expect(edit(price, '7|', '12.345|'), '7|');
    });

    test('takes a minus sign only when asked, and only first', () {
      final signed = ArabicDigitsInputFormatter.decimal(allowNegative: true);
      expect(edit(price, '|', '-|'), '|');
      expect(edit(signed, '|', '-|'), '-|');
      expect(edit(signed, '|', '\u2212|'), '-|');
      expect(edit(signed, '5|', '5-|'), '5|');
    });

    test('Arabic output uses the Arabic separator', () {
      final f = ArabicDigitsInputFormatter.decimal(
        output: DigitSet.arabicIndic,
      );
      expect(edit(f, '١٢|', '١٢.|'), '١٢٫|');
      expect(edit(f, '١٢٫|', '١٢٫5|'), '١٢٫٥|');
      expect(edit(f, '١٢٫٥|', '١٢٫٥,|'), '١٢٫٥|');
    });

    test('whatever is typed, the text stays parseable', () {
      const keys = ['٠', '٥', '9', '٫', '.', ',', '،', 'x', ' ', '-'];
      var value = TextEditingValue.empty;
      var seed = 7;
      for (var i = 0; i < 4000; i++) {
        seed = (seed * 1103515245 + 12345) & 0x7fffffff;
        final caret = value.selection.isValid ? value.selection.baseOffset : 0;
        final TextEditingValue next;
        if (seed % 4 == 0 && caret > 0) {
          next = TextEditingValue(
            text: value.text.replaceRange(caret - 1, caret, ''),
            selection: TextSelection.collapsed(offset: caret - 1),
          );
        } else {
          final key = keys[(seed >> 8) % keys.length];
          next = TextEditingValue(
            text: value.text.replaceRange(caret, caret, key),
            selection: TextSelection.collapsed(offset: caret + 1),
          );
        }
        value = price.formatEditUpdate(value, next);
        expect(value.text, matches(RegExp(r'^\d*\.?\d{0,2}$')));
        expect(
          value.selection.baseOffset,
          inInclusiveRange(0, value.text.length),
        );
      }
    });
  });

  testWidgets('a real field shows Western digits', (tester) async {
    final controller = TextEditingController();
    final focusNode = FocusNode();
    addTearDown(controller.dispose);
    addTearDown(focusNode.dispose);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.rtl,
        child: MediaQuery(
          data: const MediaQueryData(),
          child: EditableText(
            controller: controller,
            focusNode: focusNode,
            style: const TextStyle(),
            cursorColor: const Color(0xFF000000),
            backgroundCursorColor: const Color(0xFF000000),
            inputFormatters: [ArabicDigitsInputFormatter()],
          ),
        ),
      ),
    );
    await tester.enterText(find.byType(EditableText), '٠١٠٠١٢٣');
    expect(controller.text, '0100123');
  });

  group('ArabicPlural', () {
    test('follows the CLDR rules', () {
      const samples = {
        ArabicPlural.zero: [0],
        ArabicPlural.one: [1],
        ArabicPlural.two: [2],
        ArabicPlural.few: [3, 10, 103, 110, 1003],
        ArabicPlural.many: [11, 26, 99, 111, 1011],
        ArabicPlural.other: [100, 101, 102, 200, 202, 1000, 1000000],
      };
      samples.forEach((category, counts) {
        for (final n in counts) {
          expect(ArabicPlural.of(n), category, reason: '$n');
          expect(ArabicPlural.of(-n), category, reason: '-$n');
        }
      });
    });
  });

  group('ArabicNoun', () {
    const book = ArabicNoun(
      singular: 'كتاب',
      dual: 'كتابان',
      plural: 'كتب',
      accusative: 'كتابًا',
      dualOblique: 'كتابين',
      none: 'لا توجد كتب',
    );

    test('agrees with its number', () {
      expect(book.count(0), 'لا توجد كتب');
      expect(book.count(1), 'كتاب');
      expect(book.count(2), 'كتابان');
      expect(book.count(2, oblique: true), 'كتابين');
      expect(book.count(3), '3 كتب');
      expect(book.count(10), '10 كتب');
      expect(book.count(11), '11 كتابًا');
      expect(book.count(100), '100 كتاب');
      expect(book.count(102), '102 كتاب');
      expect(book.count(103), '103 كتب');
      expect(book.count(-1), '-1 كتاب');
    });

    test('writes the digits you ask for', () {
      expect(book.count(15, digits: DigitSet.arabicIndic), '١٥ كتابًا');
    });

    test('falls back when the optional forms are missing', () {
      const day = ArabicNoun(singular: 'يوم', dual: 'يومان', plural: 'أيام');
      expect(day.count(0), '0 يوم');
      expect(day.count(12), '12 يوم');
      expect(day.count(2, oblique: true), 'يومان');
    });
  });

  test('isolateLtr wraps the text', () {
    expect(isolateLtr('+20 100'), '\u2066+20 100\u2069');
  });
}
