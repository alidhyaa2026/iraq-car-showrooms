import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import 'auth_and_profile.dart';
import 'car_details_and_payment.dart';
import 'supabase_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SupabaseService.initialize();
  runApp(const IraqCarShowroomsApp());
}

class IraqCarShowroomsApp extends StatefulWidget {
  const IraqCarShowroomsApp({super.key});

  @override
  State<IraqCarShowroomsApp> createState() => _IraqCarShowroomsAppState();
}

class _IraqCarShowroomsAppState extends State<IraqCarShowroomsApp> {
  ThemeMode _themeMode = ThemeMode.light;

  void _toggleTheme() {
    setState(() {
      _themeMode =
          _themeMode == ThemeMode.light ? ThemeMode.dark : ThemeMode.light;
    });
  }

  @override
  Widget build(BuildContext context) {
    const primaryNavy = Color(0xFF0F2C59);
    const accentGreen = Color(0xFF0F8A5F);

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'معارض العراق الإلكترونية للسيارات',
      themeMode: _themeMode,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        colorScheme: ColorScheme.fromSeed(
          seedColor: primaryNavy,
          primary: primaryNavy,
          secondary: accentGreen,
          surface: Colors.white,
        ),
        scaffoldBackgroundColor: const Color(0xFFF4F6F9),
        fontFamily: 'Cairo',
        appBarTheme: const AppBarTheme(
          backgroundColor: primaryNavy,
          foregroundColor: Colors.white,
          elevation: 0,
        ),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: primaryNavy,
          brightness: Brightness.dark,
          primary: const Color(0xFF60A5FA),
          secondary: accentGreen,
        ),
        scaffoldBackgroundColor: const Color(0xFF0B1220),
        fontFamily: 'Cairo',
      ),
      builder: (context, child) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: child!,
        );
      },
      home: MainShell(
        onToggleTheme: _toggleTheme,
        isDark: _themeMode == ThemeMode.dark,
      ),
    );
  }
}

class CarListing {
  final String id;
  final String brand;
  final String model;
  final int year;
  final String priceText;
  final String governorate;
  final String plateType;
  final String importSpec;
  final String mileage;
  final String fuel;
  final String condition;
  final bool isShowroomVerified;
  final bool hasVin;
  final bool acceptsTrade;
  final String vinNumber;
  final String categoryTag;
  final String? imageUrl;
  final String sellerPhone;
  final String sellerName;

  const CarListing({
    required this.id,
    required this.brand,
    required this.model,
    required this.year,
    required this.priceText,
    required this.governorate,
    required this.plateType,
    required this.importSpec,
    required this.mileage,
    required this.fuel,
    required this.condition,
    this.isShowroomVerified = false,
    this.hasVin = false,
    this.acceptsTrade = false,
    this.vinNumber = '',
    this.categoryTag = 'وصل حديثاً',
    this.imageUrl,
    this.sellerPhone = '',
    this.sellerName = '',
  });

  factory CarListing.fromSupabase(Map<String, dynamic> map) {
    final priceNum = num.tryParse('${map['price'] ?? 0}') ?? 0;
    final currency = (map['currency'] ?? 'USD').toString();
    final formattedPrice = currency == 'IQD'
        ? '${priceNum.toStringAsFixed(0)} د.ع'
        : '\$${priceNum.toStringAsFixed(priceNum % 1 == 0 ? 0 : 2)}';

    final showroom = map['showrooms'];
    final bool verified =
        showroom is Map && (showroom['is_verified'] == true);

    String? firstImage;
    final images = map['car_images'];
    if (images is List && images.isNotEmpty) {
      final normalImg = images.firstWhere(
        (img) => img is Map && img['image_type'] == 'normal',
        orElse: () => images.first,
      );
      if (normalImg is Map && normalImg['image_url'] != null) {
        firstImage = normalImg['image_url'].toString();
      }
    }

    String phone = '';
    String name = '';
    final userObj = map['users'];
    if (userObj is Map) {
      phone = (userObj['phone'] ?? '').toString().trim();
      name = (userObj['full_name'] ?? '').toString().trim();
    }

    final vin = (map['vin_number'] ?? '').toString().trim();

    String tag = 'وصل حديثاً';
    if (map['import_spec'] == 'وكالة / صفر') {
      tag = 'سيارات صفر';
    } else if (currency == 'USD' && priceNum > 0 && priceNum < 10000) {
      tag = 'أقل من 10 شدات';
    }

    return CarListing(
      id: (map['id'] ?? '').toString(),
      brand: (map['brand'] ?? '').toString(),
      model: (map['model'] ?? '').toString(),
      year: int.tryParse('${map['year'] ?? 2022}') ?? 2022,
      priceText: formattedPrice,
      governorate: (map['governorate'] ?? 'العراق').toString(),
      plateType: (map['plate_type'] ?? 'خصوصي').toString(),
      importSpec: (map['import_spec'] ?? 'أمريكي').toString(),
      mileage: (map['mileage'] ?? 'غير محدد').toString(),
      fuel: (map['fuel_type'] ?? 'بنزين').toString(),
      condition: (map['status'] == 'trial_active')
          ? 'تجربة مجانية'
          : 'إعلان موثق',
      isShowroomVerified: verified,
      hasVin: vin.isNotEmpty,
      acceptsTrade: map['accepts_trade'] == true,
      vinNumber: vin,
      categoryTag: tag,
      imageUrl: firstImage,
      sellerPhone: phone,
      sellerName: name,
    );
  }
}

class MainShell extends StatefulWidget {
  final VoidCallback onToggleTheme;
  final bool isDark;

  const MainShell({
    super.key,
    required this.onToggleTheme,
    required this.isDark,
  });

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;
  int _homeRefreshKey = 0;

  Future<void> _openAddCarWizard() async {
    final published = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => const AddCarWizardScreen(),
      ),
    );
    if (published == true && mounted) {
      setState(() {
        _currentIndex = 0;
        _homeRefreshKey++;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeScreen(
        key: ValueKey(_homeRefreshKey),
        onToggleTheme: widget.onToggleTheme,
        isDark: widget.isDark,
      ),
      const _PlaceholderPage(
        title: 'المعارض المعتمدة',
        subtitle: 'تصفح المعارض الموثقة حسب المحافظة مع الخريطة وأوقات العمل.',
        icon: Icons.storefront_rounded,
      ),
      const SizedBox.shrink(),
      const _PlaceholderPage(
        title: 'المفضلة وطلبات السيارات',
        subtitle: 'السيارات المحفوظة مع تنبيه انخفاض السعر + زر "ابحث لي".',
        icon: Icons.favorite_rounded,
      ),
      const ProfileScreen(),
    ];

    return Scaffold(
      body: pages[_currentIndex],
      floatingActionButton: FloatingActionButton(
        onPressed: _openAddCarWizard,
        backgroundColor: const Color(0xFF0F8A5F),
        foregroundColor: Colors.white,
        elevation: 4,
        child: const Icon(Icons.add, size: 30),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: BottomAppBar(
        shape: const CircularNotchedRectangle(),
        notchMargin: 8,
        child: SizedBox(
          height: 62,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _NavItem(
                icon: Icons.home_rounded,
                label: 'الرئيسية',
                active: _currentIndex == 0,
                onTap: () => setState(() => _currentIndex = 0),
              ),
              _NavItem(
                icon: Icons.storefront_rounded,
                label: 'المعارض',
                active: _currentIndex == 1,
                onTap: () => setState(() => _currentIndex = 1),
              ),
              const SizedBox(width: 44),
              _NavItem(
                icon: Icons.favorite_rounded,
                label: 'طلباتي',
                active: _currentIndex == 3,
                onTap: () => setState(() => _currentIndex = 3),
              ),
              _NavItem(
                icon: Icons.person_rounded,
                label: 'حسابي',
                active: _currentIndex == 4,
                onTap: () => setState(() => _currentIndex = 4),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = active
        ? Theme.of(context).colorScheme.primary
        : Theme.of(context).colorScheme.onSurface.withOpacity(0.6);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: active ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class HomeScreen extends StatefulWidget {
  final VoidCallback onToggleTheme;
  final bool isDark;

  const HomeScreen({
    super.key,
    required this.onToggleTheme,
    required this.isDark,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final List<String> _categories = const [
    'الكل',
    'وصل حديثاً',
    'سيارات صفر',
    'أقل من 10 شدات',
    'يقبل المراوس',
  ];

  String _selectedCategory = 'الكل';
  String _searchQuery = '';
  bool _isLoading = true;
  String? _errorMessage;
  List<CarListing> _allCars = [];

  @override
  void initState() {
    super.initState();
    _loadCarsFromSupabase();
  }

  Future<void> _loadCarsFromSupabase() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final rows = await SupabaseService.fetchActiveCars();
      final cars = rows.map((row) => CarListing.fromSupabase(row)).toList();
      if (!mounted) return;
      setState(() {
        _allCars = cars;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'تعذر جلب الإعلانات من قاعدة البيانات: $e';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final filteredCars = _allCars.where((car) {
      final matchesCategory = _selectedCategory == 'الكل' ||
          (_selectedCategory == 'يقبل المراوس'
              ? car.acceptsTrade
              : car.categoryTag == _selectedCategory);
      final matchesQuery = _searchQuery.isEmpty ||
          '${car.brand} ${car.model} ${car.governorate}'
              .contains(_searchQuery);
      return matchesCategory && matchesQuery;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'معارض العراق الإلكترونية',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
            Text(
              'سوق السيارات الموثوق في جميع المحافظات',
              style: TextStyle(fontSize: 11, color: Colors.white70),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'تحديث الإعلانات',
            icon: const Icon(Icons.refresh),
            onPressed: _loadCarsFromSupabase,
          ),
          IconButton(
            tooltip: widget.isDark ? 'الوضع النهاري' : 'الوضع الليلي',
            icon: Icon(widget.isDark ? Icons.light_mode : Icons.dark_mode),
            onPressed: widget.onToggleTheme,
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            color: Theme.of(context).colorScheme.primary,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1100),
                child: TextField(
                  onChanged: (v) => setState(() => _searchQuery = v.trim()),
                  decoration: InputDecoration(
                    hintText: 'ابحث عن نوع السيارة، الموديل، أو المحافظة...',
                    prefixIcon: const Icon(Icons.search),
                    filled: true,
                    fillColor: Theme.of(context).colorScheme.surface,
                    contentPadding: const EdgeInsets.symmetric(vertical: 0),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
            ),
          ),
          SizedBox(
            height: 52,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1100),
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  scrollDirection: Axis.horizontal,
                  itemCount: _categories.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final cat = _categories[index];
                    final isSelected = cat == _selectedCategory;
                    return ChoiceChip(
                      label: Text(cat),
                      selected: isSelected,
                      onSelected: (_) => setState(() => _selectedCategory = cat),
                      selectedColor: Theme.of(context).colorScheme.primary,
                      labelStyle: TextStyle(
                        color: isSelected
                            ? Colors.white
                            : Theme.of(context).colorScheme.onSurface,
                        fontWeight: FontWeight.w600,
                        fontSize: 12.5,
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _errorMessage != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.wifi_off,
                                  size: 48, color: Colors.red),
                              const SizedBox(height: 12),
                              Text(_errorMessage!, textAlign: TextAlign.center),
                              const SizedBox(height: 12),
                              ElevatedButton(
                                onPressed: _loadCarsFromSupabase,
                                child: const Text('إعادة المحاولة'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : filteredCars.isEmpty
                        ? RefreshIndicator(
                            onRefresh: _loadCarsFromSupabase,
                            child: ListView(
                              children: const [
                                SizedBox(height: 80),
                                Icon(Icons.directions_car_outlined,
                                    size: 64, color: Colors.grey),
                                SizedBox(height: 12),
                                Center(
                                  child: Text(
                                    'لا توجد سيارات منشورة مطابقة حالياً.\nاضغط زر (+) لإضافة أول سيارة!',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(color: Colors.grey),
                                  ),
                                ),
                              ],
                            ),
                          )
                        : RefreshIndicator(
                            onRefresh: _loadCarsFromSupabase,
                            child: LayoutBuilder(
                              builder: (context, constraints) {
                                final width = constraints.maxWidth;
                                int crossAxisCount = 1;
                                if (width >= 1050) {
                                  crossAxisCount = 3;
                                } else if (width >= 700) {
                                  crossAxisCount = 2;
                                }

                                if (crossAxisCount == 1) {
                                  return ListView.builder(
                                    padding: const EdgeInsets.fromLTRB(
                                        16, 6, 16, 90),
                                    itemCount: filteredCars.length,
                                    itemBuilder: (context, index) =>
                                        _CarCard(car: filteredCars[index]),
                                  );
                                }

                                return Center(
                                  child: ConstrainedBox(
                                    constraints:
                                        const BoxConstraints(maxWidth: 1180),
                                    child: GridView.builder(
                                      padding: const EdgeInsets.fromLTRB(
                                          16, 10, 16, 90),
                                      gridDelegate:
                                          SliverGridDelegateWithFixedCrossAxisCount(
                                        crossAxisCount: crossAxisCount,
                                        crossAxisSpacing: 16,
                                        mainAxisSpacing: 16,
                                        childAspectRatio: 0.94,
                                      ),
                                      itemCount: filteredCars.length,
                                      itemBuilder: (context, index) =>
                                          _CarCard(car: filteredCars[index]),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
          ),
        ],
      ),
    );
  }
}

class _CarCard extends StatelessWidget {
  final CarListing car;
  const _CarCard({required this.car});

  Future<void> _openWhatsApp(BuildContext context) async {
    final raw = car.sellerPhone.replaceAll(RegExp(r'\D'), '');
    if (raw.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('رقم هاتف البائع غير متوفر لهذا الإعلان'),
        ),
      );
      return;
    }

    String intlPhone = raw;
    if (intlPhone.startsWith('0')) {
      intlPhone = '964${intlPhone.substring(1)}';
    } else if (!intlPhone.startsWith('964') && intlPhone.length == 10) {
      intlPhone = '964$intlPhone';
    }

    final message = Uri.encodeComponent(
      'السلام عليكم، أستفسر عن سيارتك المعروضة في تطبيق معارض العراق الإلكترونية: ${car.brand} ${car.model} (${car.year}) بسعر ${car.priceText}.',
    );
    final url = Uri.parse('https://wa.me/$intlPhone?text=$message');

    final launched = await launchUrl(url, mode: LaunchMode.externalApplication);
    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذر فتح واتساب على هذا الجهاز')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final accentGreen = Theme.of(context).colorScheme.secondary;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => CarDetailsScreen(car: car)),
          );
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 16 / 9,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (car.imageUrl != null && car.imageUrl!.isNotEmpty)
                    Image.network(
                      car.imageUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => _placeholderCarBox(),
                      loadingBuilder: (context, child, progress) {
                        if (progress == null) return child;
                        return const Center(
                          child: CircularProgressIndicator(strokeWidth: 2),
                        );
                      },
                    )
                  else
                    _placeholderCarBox(),
                  Positioned(
                    top: 10,
                    right: 10,
                    child: Wrap(
                      spacing: 6,
                      children: [
                        if (car.isShowroomVerified)
                          const _StatusBadge(
                            text: 'معرض موثق',
                            color: Color(0xFF0F8A5F),
                          ),
                        if (car.hasVin)
                          const _StatusBadge(
                            text: 'شاصي متوفر',
                            color: Color(0xFF2563EB),
                          ),
                      ],
                    ),
                  ),
                  if (car.acceptsTrade)
                    const Positioned(
                      bottom: 10,
                      right: 10,
                      child: _StatusBadge(
                        text: 'يقبل المراوس',
                        color: Color(0xFFD97706),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          '${car.brand} ${car.model} - ${car.year}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        car.priceText,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: accentGreen,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '${car.governorate} • ${car.importSpec} • ${car.plateType} • ${car.fuel}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withOpacity(0.7),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            if (car.vinNumber.isNotEmpty) {
                              Clipboard.setData(
                                ClipboardData(text: car.vinNumber),
                              );
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('تم نسخ رقم الشاصي بنجاح'),
                                ),
                              );
                            }
                          },
                          icon: const Icon(Icons.copy, size: 15),
                          label: Text(
                            car.hasVin ? 'نسخ الشاصي' : 'بدون شاصي',
                            style: const TextStyle(fontSize: 11.5),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF25D366),
                            foregroundColor: Colors.white,
                          ),
                          onPressed: () => _openWhatsApp(context),
                          icon: const Icon(Icons.chat, size: 15),
                          label: const Text(
                            'واتساب البائع',
                            style: TextStyle(fontSize: 11.5),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _placeholderCarBox() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF1E3A5F), Color(0xFF0F2C59)],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
      ),
      child: const Center(
        child: Icon(
          Icons.directions_car_filled_rounded,
          size: 84,
          color: Colors.white54,
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final String text;
  final Color color;
  const _StatusBadge({required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

class AddCarWizardScreen extends StatefulWidget {
  const AddCarWizardScreen({super.key});

  @override
  State<AddCarWizardScreen> createState() => _AddCarWizardScreenState();
}

class _AddCarWizardScreenState extends State<AddCarWizardScreen> {
  int _step = 0;

  String _brand = 'تويوتا';
  String _year = '2022';
  String _governorate = 'واسط';
  String _plateType = 'واسط خصوصي';
  String _importSpec = 'أمريكي';
  String _fuelType = 'بنزين';
  String _transmission = 'أوتوماتيك';
  final _modelController = TextEditingController();

  final _priceController = TextEditingController();
  String _currency = 'USD';
  bool _isNegotiable = true;
  bool _acceptsTrade = false;
  final _tradePrefController = TextEditingController();

  bool _maskPlateWithLogo = true;
  final _vinController = TextEditingController();
  final ImagePicker _picker = ImagePicker();
  bool _isUploading = false;
  bool _isPublishing = false;
  final List<String> _normalPhotoUrls = [];
  final List<String> _accidentPhotoUrls = [];

  String _paymentMethod = 'trial';

  @override
  void dispose() {
    _modelController.dispose();
    _priceController.dispose();
    _tradePrefController.dispose();
    _vinController.dispose();
    super.dispose();
  }

  Future<void> _pickAndUploadImage({required bool isAccident}) async {
    try {
      final XFile? picked = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
      );
      if (picked == null) return;

      setState(() => _isUploading = true);
      final bytes = await picked.readAsBytes();
      final url = await SupabaseService.uploadImage(
        bucket: 'car-images',
        fileName: picked.name,
        fileBytes: bytes,
      );

      setState(() {
        if (isAccident) {
          _accidentPhotoUrls.add(url);
        } else {
          _normalPhotoUrls.add(url);
        }
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: Color(0xFF0F8A5F),
          content: Text('تم رفع الصورة بنجاح إلى السحابة!'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Colors.red.shade700,
          content: Text('فشل رفع الصورة: $e'),
        ),
      );
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  Future<void> _publishCarToSupabase() async {
    final modelText = _modelController.text.trim();
    if (modelText.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يرجى إدخال موديل السيارة أولاً')),
      );
      return;
    }

    setState(() => _isPublishing = true);

    try {
      final savedUser = await AuthSessionStorage.loadUser();
      final String? userId = savedUser?['id']?.toString();

      final parsedPrice = double.tryParse(_priceController.text.trim()) ?? 0;
      final isTrial = _paymentMethod == 'trial';
      final trialEnd = DateTime.now().add(const Duration(days: 7));

      final carData = <String, dynamic>{
        if (userId != null && userId.isNotEmpty) 'user_id': userId,
        'brand': _brand,
        'model': modelText,
        'year': int.tryParse(_year) ?? 2022,
        'governorate': _governorate,
        'plate_type': _plateType,
        'import_spec': _importSpec,
        'fuel_type': _fuelType,
        'transmission': _transmission,
        'price': parsedPrice,
        'currency': _currency,
        'is_negotiable': _isNegotiable,
        'accepts_trade': _acceptsTrade,
        'trade_preferences':
            _acceptsTrade ? _tradePrefController.text.trim() : null,
        'vin_number': _vinController.text.trim().isEmpty
            ? null
            : _vinController.text.trim(),
        'status': isTrial ? 'trial_active' : 'pending_payment',
        'trial_ends_at': isTrial ? trialEnd.toIso8601String() : null,
      };

      final carId = await SupabaseService.createCarListing(carData);

      for (final url in _normalPhotoUrls) {
        await SupabaseService.addCarImageRecord(
          carId: carId,
          imageUrl: url,
          imageType: 'normal',
          plateMasked: _maskPlateWithLogo,
        );
      }

      for (final url in _accidentPhotoUrls) {
        await SupabaseService.addCarImageRecord(
          carId: carId,
          imageUrl: url,
          imageType: 'accident',
          plateMasked: _maskPlateWithLogo,
        );
      }

      if (!mounted) return;

      if (isTrial) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: Color(0xFF0F8A5F),
            content: Text(
              'تم نشر إعلانك وحفظ الصور بنجاح ضمن التجربة المجانية (أسبوع واحد)!',
            ),
          ),
        );
        Navigator.pop(context, true);
      } else {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => PaymentScreen(
              carTitle: '$_brand $modelText ($_year)',
              isRepost: false,
            ),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Colors.red.shade700,
          content: Text('فشل حفظ الإعلان في Supabase: $e'),
        ),
      );
    } finally {
      if (mounted) setState(() => _isPublishing = false);
    }
  }

  void _nextStep() {
    if (_step < 3) {
      setState(() => _step++);
    } else {
      _publishCarToSupabase();
    }
  }

  void _prevStep() {
    if (_step > 0) setState(() => _step--);
  }

  @override
  Widget build(BuildContext context) {
    final stepTitles = [
      '1. بيانات السيارة',
      '2. السعر والمراوس',
      '3. الصور والشاصي',
      '4. المعاينة والنشر',
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('إضافة سيارة جديدة')),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            color: Theme.of(context).colorScheme.surface,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  stepTitles[_step],
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: (_step + 1) / 4,
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(999),
                  color: const Color(0xFF0F8A5F),
                ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 680),
                  child: _buildCurrentStep(),
                ),
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.all(16),
              color: Theme.of(context).colorScheme.surface,
              child: Row(
                children: [
                  if (_step > 0)
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _isPublishing ? null : _prevStep,
                        child: const Text('السابق'),
                      ),
                    ),
                  if (_step > 0) const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0F8A5F),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      onPressed:
                          (_isUploading || _isPublishing) ? null : _nextStep,
                      child: _isPublishing
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              _step == 3 ? 'نشر الإعلان الآن' : 'التالي',
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCurrentStep() {
    switch (_step) {
      case 0:
        return Column(
          children: [
            _buildDropdown(
              'الشركة المصنّعة',
              _brand,
              ['تويوتا', 'هيونداي', 'كيا', 'نيسان', 'شفروليه', 'فورد', 'جيب'],
              (v) => setState(() => _brand = v!),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _modelController,
              decoration: const InputDecoration(
                labelText: 'الموديل (مثال: كامري LE)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            _buildDropdown(
              'سنة الصنع',
              _year,
              List.generate(18, (i) => (2026 - i).toString()),
              (v) => setState(() => _year = v!),
            ),
            const SizedBox(height: 12),
            _buildDropdown(
              'المحافظة',
              _governorate,
              [
                'واسط', 'بغداد', 'البصرة', 'النجف',
                'كربلاء', 'بابل', 'أربيل', 'الموصل',
              ],
              (v) => setState(() => _governorate = v!),
            ),
            const SizedBox(height: 12),
            _buildDropdown(
              'نوع اللوحة / الترقيم',
              _plateType,
              [
                'واسط خصوصي', 'بغداد خصوصي', 'أربيل',
                'دهوك', 'فحص مؤقت', 'منفيست',
              ],
              (v) => setState(() => _plateType = v!),
            ),
            const SizedBox(height: 12),
            _buildDropdown(
              'الوارد / المواصفات',
              _importSpec,
              ['أمريكي', 'خليجي', 'كوري', 'كندي', 'وكالة / صفر'],
              (v) => setState(() => _importSpec = v!),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _buildDropdown(
                    'الوقود',
                    _fuelType,
                    ['بنزين', 'هايبرد', 'كهربائي', 'ديزل'],
                    (v) => setState(() => _fuelType = v!),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _buildDropdown(
                    'ناقل الحركة',
                    _transmission,
                    ['أوتوماتيك', 'عادي'],
                    (v) => setState(() => _transmission = v!),
                  ),
                ),
              ],
            ),
          ],
        );
      case 1:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: TextField(
                    controller: _priceController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'السعر المطلوب',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _buildDropdown(
                    'العملة',
                    _currency,
                    ['USD', 'IQD'],
                    (v) => setState(() => _currency = v!),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SwitchListTile(
              title: const Text('السعر قابل للتفاوض'),
              value: _isNegotiable,
              onChanged: (v) => setState(() => _isNegotiable = v),
            ),
            SwitchListTile(
              title: const Text('أقبل المراوس (المبادلة بسيارة أخرى)'),
              value: _acceptsTrade,
              onChanged: (v) => setState(() => _acceptsTrade = v),
            ),
            if (_acceptsTrade) ...[
              const SizedBox(height: 8),
              TextField(
                controller: _tradePrefController,
                decoration: const InputDecoration(
                  labelText: 'بماذا تقبل المراوس؟ (مثال: تويوتا أحدث)',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ],
        );
      case 2:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SwitchListTile(
              title: const Text('إخفاء رقم اللوحة تلقائياً بشعار التطبيق'),
              subtitle: const Text('لحماية خصوصية البائع قبل نشر الصور'),
              value: _maskPlateWithLogo,
              onChanged: (v) => setState(() => _maskPlateWithLogo = v),
            ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: _isUploading
                  ? null
                  : () => _pickAndUploadImage(isAccident: false),
              icon: _isUploading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.add_a_photo),
              label: Text(
                'رفع صور السيارة الكاملة (تم رفع: ${_normalPhotoUrls.length})',
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _isUploading
                  ? null
                  : () => _pickAndUploadImage(isAccident: true),
              icon: const Icon(Icons.warning_amber_rounded),
              label: Text(
                'رفع صور الحادث / السونار (تم رفع: ${_accidentPhotoUrls.length})',
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _vinController,
              decoration: const InputDecoration(
                labelText: 'رقم الشاصي (VIN) - يزيد ثقة المشتري',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        );
      default:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$_brand ${_modelController.text} ($_year)',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text('المحافظة: $_governorate | اللوحة: $_plateType'),
                    Text('الوارد: $_importSpec | الوقود: $_fuelType'),
                    Text(
                      'الصور المرفوعة: ${_normalPhotoUrls.length + _accidentPhotoUrls.length}',
                    ),
                    Text(
                      'السعر: ${_priceController.text.isEmpty ? "لم يحدد" : _priceController.text} $_currency',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF0F8A5F),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'اختر طريقة النشر:',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
            RadioListTile(
              title: const Text('تجربة مجانية لمدة أسبوع (7 أيام)'),
              subtitle: const Text('يصل إشعار واتساب تلقائي عند انتهاء الأسبوع'),
              value: 'trial',
              groupValue: _paymentMethod,
              onChanged: (v) => setState(() => _paymentMethod = v!),
            ),
            RadioListTile(
              title: const Text('نشر لمدة شهر — 10,000 د.ع (زين كاش)'),
              value: 'zaincash',
              groupValue: _paymentMethod,
              onChanged: (v) => setState(() => _paymentMethod = v!),
            ),
            RadioListTile(
              title: const Text('نشر لمدة شهر — 10,000 د.ع (الرافدين ماستر/فيزا)'),
              value: 'rafidain',
              groupValue: _paymentMethod,
              onChanged: (v) => setState(() => _paymentMethod = v!),
            ),
          ],
        );
    }
  }

  Widget _buildDropdown(
    String label,
    String value,
    List<String> items,
    ValueChanged<String?> onChanged,
  ) {
    return DropdownButtonFormField<String>(
      value: value,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
      items: items
          .map((item) => DropdownMenuItem(value: item, child: Text(item)))
          .toList(),
      onChanged: onChanged,
    );
  }
}

class _PlaceholderPage extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  const _PlaceholderPage({
    required this.title,
    required this.subtitle,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 64, color: Theme.of(context).colorScheme.primary),
              const SizedBox(height: 16),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.grey),
              ),
            ],
          ),
        ),
      ),
    );
  }
}