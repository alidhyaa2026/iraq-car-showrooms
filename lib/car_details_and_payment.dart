import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'main.dart';

class CarDetailsScreen extends StatelessWidget {
  final CarListing car;

  const CarDetailsScreen({super.key, required this.car});

  @override
  Widget build(BuildContext context) {
    final accentGreen = Theme.of(context).colorScheme.secondary;

    return Scaffold(
      appBar: AppBar(
        title: Text('${car.brand} ${car.model}'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            height: 220,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: const LinearGradient(
                colors: [Color(0xFF1E3A5F), Color(0xFF0F2C59)],
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
              ),
            ),
            child: const Center(
              child: Icon(
                Icons.directions_car_filled_rounded,
                size: 96,
                color: Colors.white54,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  '${car.brand} ${car.model} - ${car.year}',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Text(
                car.priceText,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: accentGreen,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('المحافظة: ${car.governorate}'),
                  const SizedBox(height: 6),
                  Text('اللوحة: ${car.plateType}'),
                  const SizedBox(height: 6),
                  Text('الوارد: ${car.importSpec}'),
                  const SizedBox(height: 6),
                  Text('المسافة المقطوعة: ${car.mileage}'),
                  const SizedBox(height: 6),
                  Text('الوقود: ${car.fuel}'),
                  const SizedBox(height: 6),
                  Text('الحالة: ${car.condition}'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (car.hasVin && car.vinNumber.isNotEmpty)
            OutlinedButton.icon(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: car.vinNumber));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('تم نسخ رقم الشاصي بنجاح')),
                );
              },
              icon: const Icon(Icons.copy),
              label: Text('نسخ رقم الشاصي: ${car.vinNumber}'),
            ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF25D366),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('جاري فتح واتساب البائع...')),
              );
            },
            icon: const Icon(Icons.chat),
            label: const Text('تواصل مع البائع عبر واتساب'),
          ),
          const SizedBox(height: 10),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0F2C59),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => PaymentScreen(
                    carTitle: '${car.brand} ${car.model} (${car.year})',
                    isRepost: true,
                  ),
                ),
              );
            },
            icon: const Icon(Icons.payments_outlined),
            label: const Text('تفعيل / تجديد الإعلان (زين كاش أو الرافدين)'),
          ),
        ],
      ),
    );
  }
}

class PaymentScreen extends StatefulWidget {
  final String carTitle;
  final bool isRepost;

  const PaymentScreen({
    super.key,
    required this.carTitle,
    this.isRepost = false,
  });

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  String _method = 'zaincash';
  final _refController = TextEditingController();
  bool _receiptAttached = false;

  @override
  void dispose() {
    _refController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final amountText = widget.isRepost ? '5,000 د.ع' : '10,000 د.ع';

    return Scaffold(
      appBar: AppBar(
        title: const Text('الدفع وتأكيد الإعلان'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF0F2C59).withOpacity(0.08),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: const Color(0xFF0F2C59).withOpacity(0.2),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.carTitle,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'المبلغ المطلوب: $amountText (لمدة 30 يوماً)',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0F8A5F),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'اختر طريقة الدفع:',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
            RadioListTile<String>(
              title: const Text('زين كاش (ZainCash)'),
              subtitle: const Text('تحويل إلى رقم محفظة التطبيق'),
              value: 'zaincash',
              groupValue: _method,
              onChanged: (v) => setState(() => _method = v!),
            ),
            RadioListTile<String>(
              title: const Text('مصرف الرافدين (ماستر / فيزا)'),
              subtitle: const Text('تحويل إلى بطاقة التطبيق'),
              value: 'rafidain',
              groupValue: _method,
              onChanged: (v) => setState(() => _method = v!),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _refController,
              decoration: const InputDecoration(
                labelText: 'رقم العملية / الإيصال (اختياري)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: () => setState(() => _receiptAttached = true),
              icon: Icon(
                _receiptAttached ? Icons.check_circle : Icons.upload_file,
                color: _receiptAttached ? const Color(0xFF0F8A5F) : null,
              ),
              label: Text(
                _receiptAttached
                    ? 'تم إرفاق صورة إيصال التحويل'
                    : 'إرفاق صورة إيصال التحويل',
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0F8A5F),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                ),
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      backgroundColor: Color(0xFF0F8A5F),
                      content: Text(
                        'تم إرسال طلب الدفع بنجاح! سيتم التفعيل بعد المراجعة.',
                      ),
                    ),
                  );
                  Navigator.pop(context);
                },
                child: const Text(
                  'إرسال إيصال الدفع للمراجعة',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}