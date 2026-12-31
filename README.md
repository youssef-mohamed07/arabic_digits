# arabic_digits

Numbers in Arabic Flutter apps: fields that accept the digits people type, parsing that doesn't guess, and nouns that agree with their count. No dependencies besides Flutter.

## The problem

Many Arabic keyboards type `٠١٢٣` instead of `0123`. `FilteringTextInputFormatter.digitsOnly` only allows `0-9`, so in a phone, code or price field those users press keys and nothing appears. Without the filter, the text gets through and `int.parse` or your API may reject it.

```dart
TextField(
  keyboardType: TextInputType.phone,
  inputFormatters: [ArabicDigitsInputFormatter()],
)
```

Typing `٠١٠٠` now puts `0100` in the controller. The caret stays in place when the user edits the middle of the number, and leading zeros are kept.

<img src="https://raw.githubusercontent.com/youssef-mohamed07/arabic_digits/main/screenshots/demo.png" width="360" alt="The demo app: digits typed on an Arabic keyboard arrive as 01009123 and 125.50, above the text ٣ طلبات">

## Install

```sh
flutter pub add arabic_digits
```

```dart
import 'package:arabic_digits/arabic_digits.dart';
```

## Number fields

```dart
// Phone numbers, one-time codes, quantities
ArabicDigitsInputFormatter()

// Prices: one decimal separator, typed as ٫ . , or ،
ArabicDigitsInputFormatter.decimal(decimalDigits: 2)

// Temperatures, balances
ArabicDigitsInputFormatter.decimal(allowNegative: true)

// Show Arabic digits in the field instead
ArabicDigitsInputFormatter(output: DigitSet.arabicIndic)
```

Pasted prices such as `١٬٢٣٤٫٥٠` and `1,234.50` become `1234.50`. A price that could be misread, such as `1.234,50`, is refused and the field keeps its old value.

The digits-only formatter keeps digits and drops everything else, separators included, so use `.decimal` for amounts.

## Converting and parsing

```dart
toArabicDigits(2026);            // ٢٠٢٦
toWesternDigits('٢٠٢٦');         // 2026
convertDigits('42', to: DigitSet.persian); // ۴۲

tryParseNumber('١٬٢٣٤٫٥');       // 1234.5
tryParseNumber('1,5');           // null: one and a half, or fifteen?
```

`tryParseNumber` also ignores the invisible direction marks that come along when a number is copied out of Arabic text.

## Counting nouns

Arabic has a form for one, a form for two, a plural for 3 to 10 and another ending from 11 to 99.

```dart
const book = ArabicNoun(
  singular: 'كتاب',
  dual: 'كتابان',
  plural: 'كتب',
  accusative: 'كتابًا',
  none: 'لا توجد كتب',
);

book.count(0);   // لا توجد كتب
book.count(1);   // كتاب
book.count(2);   // كتابان
book.count(5);   // 5 كتب
book.count(11);  // 11 كتابًا
book.count(100); // 100 كتاب
book.count(5, digits: DigitSet.arabicIndic); // ٥ كتب
```

For full sentences, write ICU plurals in your ARB files instead, so a translator sees the whole sentence. [Arabic plurals in Flutter with intl](https://www.youssefmohamed.dev/blog/flutter-arabic-plurals-intl) shows how.

## Phone numbers inside Arabic text

```dart
Text('اتصل بنا على ${isolateLtr('+20 100 000 0000')}');
```

Without the isolate, the plus sign and the groups change places in a right-to-left paragraph.

## What it leaves out

Thousands separators for display, currencies and dates belong to [`intl`](https://pub.dev/packages/intl). Writing a number out in words (تفقيط) is covered by other packages.

## بالعربي

حزمة صغيرة لأرقام تطبيقات Flutter العربية: حقول تقبل `٠١٢` من لوحة المفاتيح العربية وتحفظها `012`، وتحويل بين الأرقام، وقراءة آمنة للأسعار المنسوخة، وصيغ المفرد والمثنى والجمع بعد العدد.

## Author

[Youssef Mohamed](https://www.youssefmohamed.dev), a Flutter developer in Cairo. More on Arabic apps: [Arabic and RTL in Flutter, a practical guide](https://www.youssefmohamed.dev/blog/flutter-rtl-arabic-guide). Bug reports and pull requests are welcome.
