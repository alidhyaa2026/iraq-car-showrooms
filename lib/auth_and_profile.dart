import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'supabase_service.dart';
import 'car_details_and_payment.dart';

typedef JsonMap = Map<String, dynamic>;

class AuthSessionStorage {
  static const String _userKey = 'saved_user_profile';

  static Future<void> saveUser(JsonMap user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userKey, jsonEncode(user));
  }

  static Future<JsonMap?> loadUser() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_userKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
      if (decoded is Map) {
        return JsonMap.from(decoded);
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  static Future<void> clearUser() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_userKey);
  }
}

class AuthScreen extends StatefulWidget {
  final ValueChanged<JsonMap> onAuthSuccess;

  const AuthScreen({super.key, required this.onAuthSuccess});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _districtController = TextEditingController();

  final _showroomNameController = TextEditingController();
  final _showroomAddressController = TextEditingController();
  final _showroomHoursController = TextEditingController(text: '9:00 ص - 9:00 م');

  String _governorate = 'واسط';
  String _role = 'seller';
  bool _isLoading = false;

  final List<String> _governorates = const [
    'واسط', 'بغداد', 'البصرة', 'النجف', 'كربلاء', 'بابل',
    'ذي قار', 'ميسان', 'المثنى', 'الديوانية', 'ديالى', 'صلاح الدين',
    'الأنبار', 'نينوى', 'كركوك', 'أربيل', 'السليمانية', 'دهوك',
  ];

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _districtController.dispose();
    _showroomNameController.dispose();
    _showroomAddressController.dispose();
    _showroomHoursController.dispose();
    super.dispose();
  }

  Future<void> _submitAuth() async {
    final fullName = _nameController.text.trim();
    final phone = _phoneController.text.trim();

    if (fullName.isEmpty || phone.length < 10) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('يرجى إدخال الاسم الكامل ورقم هاتف عراقي صحيح'),
        ),
      );
      return;
    }

    if (_role == 'showroom' && _showroomNameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يرجى إدخال اسم المعرض')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final client = SupabaseService.client;
      final existingUser = await client
          .from('users')
          .select()
          .eq('phone', phone)
          .maybeSingle();

      JsonMap userRecord;

      if (existingUser != null) {
        userRecord = JsonMap.from(existingUser);
      } else {
        final insertedUser = await client
            .from('users')
            .insert({
              'full_name': fullName,
              'phone': phone,
              'governorate': _governorate,
              'district': _districtController.text.trim().isEmpty
                  ? null
                  : _districtController.text.trim(),
              'role': _role,
            })
            .select()
            .single();

        userRecord = JsonMap.from(insertedUser);

        if (_role == 'showroom') {
          await client.from('showrooms').insert({
            'owner_id': userRecord['id'],
            'name': _showroomNameController.text.trim(),
            'governorate': _governorate,
            'address': _showroomAddressController.text.trim(),
            'working_hours': _showroomHoursController.text.trim(),
            'phone_whatsapp': phone,
            'is_verified': false,
          });
        }
      }

      // حفظ بيانات المستخدم بشكل دائم في الجهاز / المتصفح
      await AuthSessionStorage.saveUser(userRecord);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF0F8A5F),
          content: Text('أهلاً بك، ${userRecord['full_name']}! تم حفظ تسجيل دخولك.'),
        ),
      );
      widget.onAuthSuccess(userRecord);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Colors.red.shade700,
          content: Text('حدث خطأ أثناء الاتصال: $e'),
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('تسجيل الدخول / إنشاء حساب')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 110),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'مرحباً بك في معارض العراق الإلكترونية للسيارات',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            const Text(
              'سجّل برقم هاتفك لنشر إعلانك مجاناً لمدة أسبوع، أو لإدارة معرضك المعتمد.',
              style: TextStyle(color: Colors.grey, fontSize: 13),
            ),
            const SizedBox(height: 20),
            const Text(
              'نوع الحساب:',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: ChoiceChip(
                    label: const Center(child: Text('بائع فردي / مشتري')),
                    selected: _role == 'seller',
                    onSelected: (_) => setState(() => _role = 'seller'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ChoiceChip(
                    label: const Center(child: Text('صاحب معرض')),
                    selected: _role == 'showroom',
                    onSelected: (_) => setState(() => _role = 'showroom'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'الاسم الكامل',
                prefixIcon: Icon(Icons.person_outline),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              textDirection: TextDirection.ltr,
              decoration: const InputDecoration(
                labelText: 'رقم الهاتف (مثال: 07701234567)',
                prefixIcon: Icon(Icons.phone_android),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _governorate,
              decoration: const InputDecoration(
                labelText: 'المحافظة',
                prefixIcon: Icon(Icons.location_on_outlined),
                border: OutlineInputBorder(),
              ),
              items: _governorates
                  .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                  .toList(),
              onChanged: (v) => setState(() => _governorate = v!),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _districtController,
              decoration: const InputDecoration(
                labelText: 'القضاء / الناحية (اختياري)',
                prefixIcon: Icon(Icons.map_outlined),
                border: OutlineInputBorder(),
              ),
            ),
            if (_role == 'showroom') ...[
              const SizedBox(height: 20),
              const Divider(),
              const SizedBox(height: 8),
              const Text(
                'بيانات المعرض المعتمد',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _showroomNameController,
                decoration: const InputDecoration(
                  labelText: 'اسم المعرض الرسمي',
                  prefixIcon: Icon(Icons.storefront_outlined),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _showroomAddressController,
                decoration: const InputDecoration(
                  labelText: 'العنوان الكامل / المنطقة',
                  prefixIcon: Icon(Icons.place_outlined),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _showroomHoursController,
                decoration: const InputDecoration(
                  labelText: 'أوقات العمل',
                  prefixIcon: Icon(Icons.access_time),
                  border: OutlineInputBorder(),
                ),
              ),
            ],
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0F8A5F),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                ),
                onPressed: _isLoading ? null : _submitAuth,
                child: _isLoading
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text(
                        'دخول / إنشاء الحساب',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  JsonMap? _currentUser;
  bool _isRestoring = true;

  @override
  void initState() {
    super.initState();
    _restoreSavedUser();
  }

  Future<void> _restoreSavedUser() async {
    final saved = await AuthSessionStorage.loadUser();
    if (!mounted) return;
    setState(() {
      _currentUser = saved;
      _isRestoring = false;
    });
  }

  Future<void> _logout() async {
    await AuthSessionStorage.clearUser();
    if (!mounted) return;
    setState(() => _currentUser = null);
  }

  @override
  Widget build(BuildContext context) {
    if (_isRestoring) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_currentUser == null) {
      return AuthScreen(
        onAuthSuccess: (user) => setState(() => _currentUser = user),
      );
    }

    final user = _currentUser!;
    final isShowroom = user['role'] == 'showroom';
    final referralCode = user['referral_code'] ?? 'IRAQ2026';

    return Scaffold(
      appBar: AppBar(
        title: const Text('حسابي وإعلاناتي'),
        actions: [
          IconButton(
            tooltip: 'تسجيل الخروج',
            icon: const Icon(Icons.logout),
            onPressed: _logout,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 110),
        children: [
          Card(
            child: ListTile(
              leading: CircleAvatar(
                radius: 26,
                backgroundColor: const Color(0xFF0F2C59),
                child: Icon(
                  isShowroom ? Icons.storefront : Icons.person,
                  color: Colors.white,
                ),
              ),
              title: Text(
                user['full_name'] ?? '',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(
                '${user['governorate']} • ${user['phone']}\n${isShowroom ? "صاحب معرض معتمد" : "بائع فردي / مشتري"}',
              ),
              isThreeLine: true,
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: ListTile(
              leading: const Icon(Icons.card_giftcard, color: Color(0xFF0F8A5F)),
              title: const Text('كود الدعوة الخاص بك'),
              subtitle: Text('شارك الكود ($referralCode) واحصل على تمديد مجاني'),
              trailing: IconButton(
                icon: const Icon(Icons.copy),
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: referralCode.toString()));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('تم نسخ كود الدعوة بنجاح')),
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0F8A5F),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const PaymentScreen(
                    carTitle: 'تجديد / تفعيل إعلان',
                    isRepost: true,
                  ),
                ),
              );
            },
            icon: const Icon(Icons.payments_outlined),
            label: const Text('إرسال إيصال دفع (زين كاش / الرافدين)'),
          ),
        ],
      ),
    );
  }
}