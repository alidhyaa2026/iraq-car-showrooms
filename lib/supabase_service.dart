import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';

typedef CarMap = Map<String, dynamic>;
typedef CarList = List<CarMap>;

class SupabaseService {
  static const String supabaseUrl = 'https://xcrbhllhztjodbgvpgcb.supabase.co';
  static const String supabaseAnonKey = 'sb_publishable_ZldvCBEQdSfq5nxlNclPYg_B_yssvEU';

  static SupabaseClient get client => Supabase.instance.client;

  static Future<void> initialize() async {
    await Supabase.initialize(
      url: supabaseUrl,
      anonKey: supabaseAnonKey,
    );
  }

  /// جلب جميع الإعلانات النشطة أو التجريبية مع صورها وحالة توثيق المعرض ورقم هاتف البائع
  static Future<CarList> fetchActiveCars() async {
    final res = await client
        .from('cars')
        .select('*, car_images(*), showrooms(is_verified), users!cars_seller_id_fkey(full_name, phone)')
        .inFilter('status', ['active', 'trial_active'])
        .order('created_at', ascending: false);
    return CarList.from(res);
  }

  /// رفع صورة (سيارة أو حادث أو وصل دفع) إلى التخزين السحابي وإرجاع رابطها العام
  static Future<String> uploadImage({
    required String bucket,
    required String fileName,
    required Uint8List fileBytes,
  }) async {
    final uniqueName = '${DateTime.now().millisecondsSinceEpoch}_$fileName';
    final path = 'uploads/$uniqueName';

    await client.storage.from(bucket).uploadBinary(
          path,
          fileBytes,
          fileOptions: const FileOptions(upsert: true),
        );

    return client.storage.from(bucket).getPublicUrl(path);
  }

  /// إنشاء سجل إعلان سيارة جديد وإرجاع معرّف السيارة (id)
  static Future<String> createCarListing(CarMap carData) async {
    final res = await client
        .from('cars')
        .insert(carData)
        .select('id')
        .single();
    return res['id'].toString();
  }

  /// ربط رابط صورة مرفوعة بجدول صور السيارات (car_images)
  static Future<void> addCarImageRecord({
    required String carId,
    required String imageUrl,
    required String imageType,
    bool plateMasked = true,
  }) async {
    await client.from('car_images').insert({
      'car_id': carId,
      'image_url': imageUrl,
      'image_type': imageType,
      'plate_masked': plateMasked,
    });
  }

  /// إرسال وصل دفع (زين كاش / الرافدين) للمراجعة في admin.html
  static Future<void> submitPaymentReceipt({
    required String userId,
    required String method,
    required double amount,
    required String receiptUrl,
    String? carId,
    String? notes,
  }) async {
    await client.from('payments').insert({
      'user_id': userId,
      if (carId != null) 'car_id': carId,
      'method': method,
      'amount': amount,
      'receipt_url': receiptUrl,
      'status': 'pending',
      'notes': notes,
    });
  }
}
