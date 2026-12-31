import 'package:arabic_digits/arabic_digits.dart';
import 'package:material_ui/material_ui.dart';

void main() => runApp(const DemoApp());

const order = ArabicNoun(
  singular: 'طلب',
  dual: 'طلبان',
  plural: 'طلبات',
  accusative: 'طلبًا',
  none: 'لا توجد طلبات',
);

class DemoApp extends StatelessWidget {
  const DemoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: const Color(0xFF0F766E)),
      home: const Directionality(
        textDirection: TextDirection.rtl,
        child: DemoScreen(),
      ),
    );
  }
}

class DemoScreen extends StatefulWidget {
  const DemoScreen({super.key});

  @override
  State<DemoScreen> createState() => _DemoScreenState();
}

class _DemoScreenState extends State<DemoScreen> {
  final phone = TextEditingController();
  final price = TextEditingController();
  int orders = 3;

  @override
  void dispose() {
    phone.dispose();
    price.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final amount = tryParseNumber(price.text);
    return Scaffold(
      appBar: AppBar(title: const Text('arabic_digits')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              TextField(
                controller: phone,
                textDirection: TextDirection.ltr,
                keyboardType: TextInputType.phone,
                inputFormatters: [ArabicDigitsInputFormatter()],
                decoration: const InputDecoration(
                  labelText: 'رقم الموبايل',
                  border: OutlineInputBorder(),
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 8),
              Text('القيمة في الكود: ${isolateLtr('"${phone.text}"')}'),
              const SizedBox(height: 28),
              TextField(
                controller: price,
                textDirection: TextDirection.ltr,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  ArabicDigitsInputFormatter.decimal(decimalDigits: 2),
                ],
                decoration: const InputDecoration(
                  labelText: 'السعر',
                  border: OutlineInputBorder(),
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 8),
              Text('القيمة في الكود: ${amount ?? '-'}'),
              const SizedBox(height: 28),
              Text(
                order.count(orders, digits: DigitSet.arabicIndic),
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              Slider(
                value: orders.toDouble(),
                max: 120,
                divisions: 120,
                onChanged: (value) => setState(() => orders = value.round()),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
