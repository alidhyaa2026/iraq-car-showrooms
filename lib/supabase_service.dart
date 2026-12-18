import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseService {
  // ضع بيانات مشروعك من موقع Supabase هنا:
  // Project Settings -> API
  static const String supabaseUrl = 'https://xcrbhllhztjodbgvpgcb.supabase.co/rest/v1/';
  static const String supabaseAnonKey = 'sb_publishable_ZldvCBEQdSfq5nxlNclPYg_B_yssvEU';

  static SupabaseClient get client => Supabase.instance.client;

  /// تهيئة الاتصال بقاعدة البيانات عند تشغيل التطبيق
  static Future<void> initialize() async {
    await Supabase.initialize(
      url: supabaseUrl,
      anonKey: supabaseAnonKey,
    );
  }

  // =========================================================================
  // 1. جلب السيارات النشطة (التجربة المجانية + المدفوعة)
  // =========================================================================
  static Future<List>> fetchActiveCars({
    String? brand,
    String? governorate,
    bool? acceptsTrade,
  }) async {
    var query = client
        .from('cars')
        .select('*, showrooms(name, is_verified), car_images(image_url, image_type)')
        .inFilter('status', ['trial_active', 'active']);

    if (brand != null && brand.isNotEmpty) {
      query = query.eq('brand', brand);
    }
    if (governorate != null && governorate.isNotEmpty) {
      query = query.eq('governorate', governorate);
    }
    if (acceptsTrade == true) {
      query = query.eq('accepts_trade', true);
    }

    final response = await query.order('is_featured', ascending: false).order('created_at', ascending: false);
    return List>.from(response);
  }

  // =========================================================================
  // 2. إضافة إعلان سيارة جديد (تجربة مجانية أسبوع أو بانتظار الدفع)
  // =========================================================================
  static Future<String> createCarListing(Map<String, dynamic> carData) async {
    final response = await client
        .from('cars')
        .insert(carData)
        .select('id')
        .single();
    return response['id'] as String;
  }

  // =========================================================================
  // 3. رفع صورة (سيارة، حادث/سونار، أو إيصال دفع) إلى Supabase Storage
  // =========================================================================
  static Future<String> uploadImage({
    required String bucket, // 'car-images' أو 'payment-receipts'
    required String fileName,
    required Uint8List fileBytes,
    String contentType = 'image/jpeg',
  }) async {
    final path = '${DateTime.now().millisecondsSinceEpoch}_$fileName';
    await client.storage.from(bucket).uploadBinary(
          path,
          fileBytes,
          fileOptions: FileOptions(contentType: contentType, upsert: false),
        );
    return client.storage.from(bucket).getPublicUrl(path);
  }

  // =========================================================================
  // 4. ربط الصورة المرفوعة بسجل السيارة
  // =========================================================================
  static Future<void> addCarImageRecord({
    required String carId,
    required String imageUrl,
    String imageType = 'normal', // 'normal' أو 'accident'
    bool plateMasked = true,
  }) async {
    await client.from('car_images').insert({
      'car_id': carId,
      'image_url': imageUrl,
      'image_type': imageType,
      'plate_masked': plateMasked,
    });
  }

  // =========================================================================
  // 5. إرسال طلب دفع (زين كاش أو الرافدين)
  // =========================================================================
  static Future<void> submitPayment({
    required String userId,
    required String? carId,
    required String paymentType, // 'new_post_10k' | 'repost_5k' | 'showroom_sub' | 'boost_ad'
    required String method,      // 'zaincash' | 'rafidain'
    required int amountIqd,
    required String receiptImageUrl,
    String? transactionRef,
  }) async {
    await client.from('payments').insert({
      'user_id': userId,
      'car_id': carId,
      'payment_type': paymentType,
      'method': method,
      'amount_iqd': amountIqd,
      'receipt_image_url': receiptImageUrl,
      'transaction_ref': transactionRef,
      'status': 'pending',
    });
  }

  // =========================================================================
  // 6. إرسال بلاغ عن إعلان مخالف
  // =========================================================================
  static Future<void> submitReport({
    required String carId,
    required String reason,
    String? details,
  }) async {
    await client.from('reports').insert({
      'car_id': carId,
      'reason': reason,
      'details': details,
    });
  }
}