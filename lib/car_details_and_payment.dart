import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'main.dart'; // للوصول إلى نموذج CarListing

// ============================================================================
// 1. شاشة تفاصيل السيارة (مع زر نسخ الشاصي، صور الحادث، والبوستر الإعلاني)
// ============================================================================
class CarDetailsScreen extends StatefulWidget {
  final CarListing car;

  const CarDetailsScreen({super.key, required this.car});

  @override
  State<CarDetailsScreen> createState() => _CarDetailsScreenState();
}

class _CarDetailsScreenState extends State<CarDetailsScreen> {
  bool _isFavorite = false;
  int _activeTab = 0; // 0: صور السيارة | 1: صور الحادث / السونار

  void _copyVin() {
    if (widget.car.vinNumber.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('لا يتوفر رقم شاصي لهذا الإعلان')),
      );
      return;
    }
    Clipboard.setData(ClipboardData(text: widget.car.vinNumber));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        backgroundColor: Color(0xFF0F8A5F),
        content: Text('تم نسخ رقم الشاصي (VIN) بنجاح — يمكنك فحصه الآن'),
      ),
    );
  }

  void _showPosterPreview() {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // تصميم البوستر الإعلاني الجاهز للمشاركة
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  gradient: const LinearGradient(
                    colors: [Color(0xFF0F2C59), Color(0xFF1E3A5F)],
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                  ),
                ),
                child: Column(
                  children: [
                    const Text(
                      'معارض العراق الإلكترونية للسيارات',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Icon(
                      Icons.directions_car_filled_rounded,
                      size: 72,
                      color: Colors.white,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      '${widget.car.brand} ${widget.car.model} -${widget.car.year}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      widget.car.priceText,
                      style: const TextStyle(
                        color: Color(0xFF34D399),
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${widget.car.governorate} • ${widget.car.importSpec} •${widget.car.plateType}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('إغلاق'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0F8A5F),
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () {
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'تم تجهيز البوستر للمشاركة في فيسبوك وواتساب وتيليجرام',
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.share, size: 18),
                      label: const Text('مشاركة'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showReportDialog() {
    String selectedReason = 'سيارة مباعة';
    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('الإبلاغ عن هذا الإعلان'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              'سيارة مباعة',
              'سعر وهمي أو غير مطابق',
              'معلومات أو صور مضللة',
              'إعلان مكرر',
            ]
                .map(
                  (reason) => RadioListTile<String>(
                    title: Text(reason),
                    value: reason,
                    groupValue: selectedReason,
                    onChanged: (v) => setDialogState(() => selectedReason = v!),
                  ),
                )
                .toList(),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red.shade700,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('شكراً لك، تم استلام البلاغ وسيتم مراجعته فوراً'),
                  ),
                );
              },
              child: const Text('إرسال البلاغ'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final car = widget.car;
    final accentGreen = Theme.of(context).colorScheme.secondary;

    return Scaffold(
      appBar: AppBar(
        title: Text('${car.brand}${car.model}'),
        actions: [
          IconButton(
            tooltip: 'مشاركة كبوستر جاهز',
            icon: const Icon(Icons.share_rounded),
            onPressed: _showPosterPreview,
          ),
          IconButton(
            tooltip: 'إبلاغ عن إعلان',
            icon: const Icon(Icons.flag_outlined),
            onPressed: _showReportDialog,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 100),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. معرض الصور مع تبويب صور الحادث / السونار
            Container(
              height: 230,
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: _activeTab == 0
                      ? [const Color(0xFF1E3A5F), const Color(0xFF0F2C59)]
                      : [const Color(0xFF7C2D12), const Color(0xFF451A03)],
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                ),
              ),
              child: Stack(
                children: [
                  Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _activeTab == 0
                              ? Icons.directions_car_filled_rounded
                              : Icons.warning_amber_rounded,
                          size: 86,
                          color: Colors.white70,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _activeTab == 0
                              ? 'صور السيارة الكاملة (اللوحة مخفية بشعار التطبيق)'
                              : 'صور الحادث قبل التصليح / تقرير السونار',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    bottom: 12,
                    right: 16,
                    left: 16,
                    child: Row(
                      children: [
                        Expanded(
                          child: ChoiceChip(
                            label: const Center(child: Text('صور السيارة')),
                            selected: _activeTab == 0,
                            onSelected: (_) => setState(() => _activeTab = 0),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ChoiceChip(
                            label: const Center(
                              child: Text('صور الحادث / السونار'),
                            ),
                            selected: _activeTab == 1,
                            onSelected: (_) => setState(() => _activeTab = 1),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 2. العنوان والسعر
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          '${car.brand} ${car.model} -${car.year}',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Text(
                        car.priceText,
                        style: TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                          color: accentGreen,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      if (car.isShowroomVerified)
                        const Chip(
                          label: Text('معرض موثق'),
                          avatar: Icon(Icons.verified, size: 18, color: Color(0xFF0F8A5F)),
                        ),
                      if (car.acceptsTrade)
                        const Chip(
                          label: Text('يقبل المراوس'),
                          avatar: Icon(Icons.swap_horiz, size: 18, color: Color(0xFFD97706)),
                        ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  // 3. صندوق رقم الشاصي (VIN) مع زر نسخ سريع
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: Theme.of(context).dividerColor.withOpacity(0.4),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.qr_code_2_rounded, size: 28),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'رقم الشاصي (VIN)',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey,
                                ),
                              ),
                              Text(
                                car.vinNumber.isNotEmpty
                                    ? car.vinNumber
                                    : 'غير مضاف من قبل البائع',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 0.6,
                                ),
                              ),
                            ],
                          ),
                        ),
                        ElevatedButton.icon(
                          onPressed: _copyVin,
                          icon: const Icon(Icons.copy, size: 16),
                          label: const Text('نسخ'),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 18),

                  // 4. المواصفات الكاملة بشكل بطاقات واضحة
                  const Text(
                    'المواصفات الفنية',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),
                  _SpecRow(label: 'المحافظة', value: car.governorate),
                  _SpecRow(label: 'نوع اللوحة', value: car.plateType),
                  _SpecRow(label: 'الوارد / المواصفات', value: car.importSpec),
                  _SpecRow(label: 'العداد', value: car.mileage),
                  _SpecRow(label: 'نوع الوقود', value: car.fuel),
                  _SpecRow(label: 'الحالة الفنية', value: car.condition),

                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _showPosterPreview,
                      icon: const Icon(Icons.image_outlined),
                      label: const Text('توليد بوستر إعلاني جاهز للمشاركة'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),

      // الشريط السفلي الثابت للتواصل السريع
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 10,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: Row(
          children: [
            IconButton.filledTonal(
              onPressed: () {
                setState(() => _isFavorite = !_isFavorite);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      _isFavorite
                          ? 'تمت الإضافة للمفضلة (سيصلك تنبيه عند انخفاض السعر)'
                          : 'تمت الإزالة من المفضلة',
                    ),
                  ),
                );
              },
              icon: Icon(
                _isFavorite ? Icons.favorite : Icons.favorite_border,
                color: _isFavorite ? Colors.red : null,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () {},
                icon: const Icon(Icons.call),
                label: const Text('اتصال مباشر'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF25D366),
                  foregroundColor: Colors.white,
                ),
                onPressed: () {},
                icon: const Icon(Icons.chat),
                label: const Text('واتساب'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SpecRow extends StatelessWidget {
  final String label;
  final String value;

  const _SpecRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.grey)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}

// ============================================================================
// 2. شاشة الدفع عبر زين كاش ومصرف الرافدين (نشر 10,000 | تجديد 5,000)
// ============================================================================
class PaymentScreen extends StatefulWidget {
  final String carTitle;
  final bool isRepost; // false = نشر جديد 10,000 | true = إعادة نشر 5,000

  const PaymentScreen({
    super.key,
    required this.carTitle,
    this.isRepost = false,
  });

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  String _method = 'zaincash'; // zaincash | rafidain
  final _refController = TextEditingController();
  bool _receiptUploaded = false;

  // ضع أرقامك الرسمية هنا لاحقاً:
  final String _zainCashNumber = '0780 000 0000';
  final String _rafidainCardNumber = '6391 0000 0000 0000';

  @override
  void dispose() {
    _refController.dispose();
    super.dispose();
  }

  void _copyAccount() {
    final value =
        _method == 'zaincash' ? _zainCashNumber : _rafidainCardNumber;
    Clipboard.setData(ClipboardData(text: value));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _method == 'zaincash'
              ? 'تم نسخ رقم محفظة زين كاش بنجاح'
              : 'تم نسخ رقم بطاقة الرافدين بنجاح',
        ),
      ),
    );
  }

  void _submitPayment() {
    if (!_receiptUploaded) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('يرجى رفع صورة إيصال التحويل (سكرين شوت) أولاً'),
        ),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        backgroundColor: Color(0xFF0F8A5F),
        content: Text(
          'تم استلام إيصالك بنجاح، سيتم مراجعة الدفع وتفعيل الإعلان لمدة شهر خلال دقائق.',
        ),
      ),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final amountText = widget.isRepost ? '5,000 د.ع' : '10,000 د.ع';
    final serviceTitle = widget.isRepost
        ? 'إعادة نشر الإعلان (شهر إضافي)'
        : 'نشر إعلان جديد (لمدة شهر كامل)';

    return Scaffold(
      appBar: AppBar(title: const Text('الدفع وتفعيل الإعلان')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ملخص المبلغ
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration