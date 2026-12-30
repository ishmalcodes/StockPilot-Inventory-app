import 'dart:async';
import 'dart:math' as math;
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'firebase_options.dart';
import 'screens/barcode_scanner_screen.dart';
import 'screens/login_screen.dart';
import 'services/auth_service.dart';
import 'services/barcode_lookup_service.dart';
import 'services/demo_data_service.dart';
import 'services/inventory_repository.dart';
import 'widgets/saas_ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const SmartInventoryApp());
}

/// Formats money as "Rs. 12,500" (adds .00 style decimals only when needed).
String rs(num value, {int? decimals}) {
  final d = decimals ?? (value % 1 == 0 ? 0 : 2);
  final parts = value.toStringAsFixed(d).split('.');
  final whole = parts[0].replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (m) => ',',
  );
  return 'Rs. ${parts.length > 1 ? '$whole.${parts[1]}' : whole}';
}

/// Fades and slides its child in once, when it first appears.
class FadeSlideIn extends StatelessWidget {
  final Widget child;
  final int delayMs;

  const FadeSlideIn({super.key, required this.child, this.delayMs = 0});

  @override
  Widget build(BuildContext context) {
    final total = 350 + delayMs;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: Duration(milliseconds: total),
      curve: Interval(delayMs / total, 1, curve: Curves.easeOut),
      builder: (context, v, child) => Opacity(
        opacity: v,
        child: Transform.translate(
          offset: Offset(0, 14 * (1 - v)),
          child: child,
        ),
      ),
      child: child,
    );
  }
}

/// Big, glowing, 3D-style app name with a vibrant gradient face.
class AppTitle3D extends StatelessWidget {
  final String text;

  const AppTitle3D({super.key, required this.text});

  @override
  Widget build(BuildContext context) {
    final base = GoogleFonts.poppins(
      fontSize: 38,
      fontWeight: FontWeight.w900,
      letterSpacing: 1.2,
      height: 1.1,
    );

    return Semantics(
      label: text,
      header: true,
      child: ExcludeSemantics(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // 1) Soft neon glow behind the text
              Text(
                text,
                style: base.copyWith(
                  color: AppColors.secondaryPink,
                  shadows: [
                    Shadow(
                      color: AppColors.secondaryPink.withAlpha(170),
                      blurRadius: 26,
                    ),
                    Shadow(
                      color: AppColors.primarySage.withAlpha(140),
                      blurRadius: 40,
                    ),
                  ],
                ),
              ),
              // 2) Dark purple layers that create the 3D depth
              for (var i = 7; i >= 1; i--)
                Transform.translate(
                  offset: Offset(i * 0.8, i * 1.0),
                  child: Text(
                    text,
                    style: base.copyWith(
                      color: Color.lerp(
                        const Color(0xFF6D3CFF),
                        const Color(0xFF0A0620),
                        i / 7,
                      ),
                    ),
                  ),
                ),
              // 3) Light outline so the letters pop
              Text(
                text,
                style: base.copyWith(
                  foreground: Paint()
                    ..style = PaintingStyle.stroke
                    ..strokeWidth = 2.5
                    ..color = Colors.white.withAlpha(230),
                ),
              ),
              // 4) Vibrant gradient face
              ShaderMask(
                shaderCallback: (rect) => const LinearGradient(
                  colors: [
                    Color(0xFFFF5C9D), // hot pink
                    Color(0xFF8E7CFF), // violet
                    Color(0xFF4DD8FF), // cyan
                  ],
                ).createShader(rect),
                child: Text(text, style: base.copyWith(color: Colors.white)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Launch screen: animated logo + StockPilot name, then fades into the app.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..forward();

  late final Animation<double> _logoScale = CurvedAnimation(
    parent: _c,
    curve: const Interval(0, 0.6, curve: Curves.elasticOut),
  );
  late final Animation<double> _textFade = CurvedAnimation(
    parent: _c,
    curve: const Interval(0.3, 1, curve: Curves.easeOut),
  );

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 2800), () {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 500),
          pageBuilder: (context, animation, secondary) => const AuthGate(),
          transitionsBuilder: (context, animation, secondary, child) =>
              FadeTransition(opacity: animation, child: child),
        ),
      );
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundCream,
      body: FloatingBackground(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ScaleTransition(
                  scale: _logoScale,
                  child: Container(
                    constraints: const BoxConstraints(maxWidth: 164),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceWhite,
                      borderRadius: BorderRadius.circular(32),
                      border: Border.all(
                        color: AppColors.primarySageTint,
                        width: 1.2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.secondaryPink.withAlpha(65),
                          blurRadius: 34,
                          spreadRadius: 1,
                        ),
                        BoxShadow(
                          color: AppColors.primarySage.withAlpha(75),
                          blurRadius: 48,
                          spreadRadius: 1,
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(31),
                      child: Image.asset(
                        'assets/stockpilot.png',
                        fit: BoxFit.contain,
                        semanticLabel: 'StockPilot logo',
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                FadeTransition(
                  opacity: _textFade,
                  child: Column(
                    children: [
                      const StockPilotMark(size: 38, showText: true),
                      const SizedBox(height: 6),
                      Text(
                        'Smart business & inventory control',
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          letterSpacing: 0.3,
                          color: AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: 132,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: const LinearProgressIndicator(
                            minHeight: 3,
                            color: AppColors.primarySage,
                            backgroundColor: AppColors.borderSubtle,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Ambient SaaS dark-mode background with subtle purple & pink radial glows.
class FloatingBackground extends StatelessWidget {
  final Widget child;

  const FloatingBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.backgroundCream,
                gradient: RadialGradient(
                  center: const Alignment(0.95, -0.9),
                  radius: 1.15,
                  colors: [
                    AppColors.primarySage.withAlpha(42),
                    AppColors.backgroundCream.withAlpha(0),
                  ],
                ),
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(-0.95, 0.85),
                    radius: 1.05,
                    colors: [
                      AppColors.secondaryPink.withAlpha(32),
                      AppColors.backgroundCream.withAlpha(0),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

/// Keeps dialogs visible above the phone keyboard.
Widget _keyboardAwareDialog(BuildContext context, Widget dialog) {
  return AnimatedPadding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    duration: const Duration(milliseconds: 150),
    curve: Curves.decelerate,
    child: MediaQuery.removeViewInsets(
      context: context,
      removeBottom: true,
      child: dialog,
    ),
  );
}

/// Fallback product categories (for legacy accounts without saved categories).
const List<String> kDefaultCategories = [
  'Protein',
  'Creatine',
  'Pre-workout',
  'Vitamins & Nutrition',
  'Shakers & Bottles',
  'Gym Accessories',
];

/// Categories that show flavor, size and expiry fields upfront.
const Set<String> kSupplementCategories = {
  'Protein',
  'Creatine',
  'Pre-workout',
  'Vitamins & Nutrition',
};

/// Resolves the category list for the active business workspace while ensuring
/// any categories already used by existing products remain accessible.
List<String> resolveBusinessCategories(
  Map<String, dynamic>? profile,
  List<Product> products,
) {
  final raw = profile?['categories'];
  final configured = <String>[];
  if (raw is List) {
    for (final item in raw) {
      final text = item.toString().trim();
      if (text.isNotEmpty &&
          !configured.any((c) => c.toLowerCase() == text.toLowerCase())) {
        configured.add(text);
      }
    }
  }
  final businessType = (profile?['businessType'] as String?)?.trim();
  final base = configured.isNotEmpty
      ? configured
      : List<String>.from(
          kBusinessCategoryPresets[businessType] ?? kDefaultCategories,
        );
  for (final p in products) {
    final c = p.category.trim();
    if (c.isNotEmpty &&
        !base.any((existing) => existing.toLowerCase() == c.toLowerCase())) {
      base.add(c);
    }
  }
  return base;
}

/// Returns a fitting icon for any business category.
IconData categoryIcon(String category) {
  final c = category.toLowerCase();
  if (c.contains('protein') ||
      c.contains('creatine') ||
      c.contains('pre-workout') ||
      c.contains('gym') ||
      c.contains('fitness')) {
    return Icons.fitness_center;
  }
  if (c.contains('shaker') || c.contains('bottle') || c.contains('beverage')) {
    return Icons.local_drink_outlined;
  }
  if (c.contains('grocery') ||
      c.contains('dairy') ||
      c.contains('snack') ||
      c.contains('grain') ||
      c.contains('food')) {
    return Icons.local_grocery_store_outlined;
  }
  if (c.contains('phone') ||
      c.contains('audio') ||
      c.contains('charger') ||
      c.contains('electron') ||
      c.contains('device')) {
    return Icons.devices_outlined;
  }
  if (c.contains('med') || c.contains('vitamin') || c.contains('aid')) {
    return Icons.medication_outlined;
  }
  if (c.contains('top') ||
      c.contains('bottom') ||
      c.contains('wear') ||
      c.contains('cloth')) {
    return Icons.checkroom_outlined;
  }
  return Icons.inventory_2_outlined;
}

const List<String> _kMonths = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

/// Formats a date like "12 Mar 2027".
String fmtDate(DateTime d) => '${d.day} ${_kMonths[d.month - 1]} ${d.year}';

/// Formats a time like "2:15 PM".
String fmtTime(DateTime d) {
  final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  final m = d.minute.toString().padLeft(2, '0');
  return '$h:$m ${d.hour >= 12 ? 'PM' : 'AM'}';
}

/// Formats a date and time like "12 Mar 2027, 2:15 PM".
String fmtDateTime(DateTime d) => '${fmtDate(d)}, ${fmtTime(d)}';

/// Normalizes a product barcode / QR value for comparison and storage.
String normalizeBarcode(String? code) => (code ?? '').trim();

/// Standard clothing sizes offered when size variants are enabled.
const List<String> kDefaultClothingSizes = [
  'XS',
  'S',
  'M',
  'L',
  'XL',
  'XXL',
];

/// Returns true ONLY when the active business workspace is Clothing & Apparel.
bool isClothingBusiness(String? businessType, [List<String> categories = const []]) {
  final t = (businessType ?? '').toLowerCase().trim();
  if (t.contains('cloth') ||
      t.contains('apparel') ||
      t.contains('fashion') ||
      t.contains('garment') ||
      t.contains('boutique') ||
      t.contains('wear')) {
    return true;
  }
  if (t.isNotEmpty) return false;
  final catText = categories.join(' ').toLowerCase();
  return catText.contains('tops') &&
      (catText.contains('bottoms') || catText.contains('outerwear'));
}

/// Product data model representing an inventory item.
class Product {
  final String id;
  String name;
  String brand;
  String category;
  String? flavor;
  String? size;
  String? barcode;
  String? description;
  String? imageUrl;
  double price; // selling price
  double? purchasePrice;
  int quantity;
  int minStockLevel; // low-stock limit
  DateTime? expiryDate;
  String? batchNumber;
  Map<String, int>? sizeStock; // optional per-size stock (Clothing & Apparel)

  Product({
    required this.id,
    required this.name,
    this.brand = '',
    required this.category,
    this.flavor,
    this.size,
    this.barcode,
    this.description,
    this.imageUrl,
    required this.price,
    this.purchasePrice,
    required this.quantity,
    this.minStockLevel = 5,
    this.expiryDate,
    this.batchNumber,
    this.sizeStock,
  });

  /// True when this product tracks individual size quantities.
  bool get hasSizeVariants => sizeStock != null && sizeStock!.isNotEmpty;

  /// Returns available stock for [sizeName], or total [quantity] when no variants.
  int stockForSize(String? sizeName) {
    if (!hasSizeVariants) return quantity;
    if (sizeName == null) return 0;
    return sizeStock![sizeName] ?? 0;
  }

  /// Sizes currently at 0 stock.
  List<String> get outOfStockSizes => !hasSizeVariants
      ? const []
      : sizeStock!.entries
          .where((e) => e.value <= 0)
          .map((e) => e.key)
          .toList();

  /// Sizes currently low in stock (`0 < qty <= minStockLevel`).
  List<String> get lowStockSizes => !hasSizeVariants
      ? const []
      : sizeStock!.entries
          .where((e) => e.value > 0 && e.value <= minStockLevel)
          .map((e) => e.key)
          .toList();

  /// Returns true if stock is completely depleted.
  bool get isOutOfStock => quantity == 0;

  /// Returns true if quantity is at or below the low-stock limit, or any
  /// individual size variant is low/out while the product still has stock.
  bool get isLowStock {
    if (quantity == 0) return false;
    if (hasSizeVariants) {
      return lowStockSizes.isNotEmpty || outOfStockSizes.isNotEmpty;
    }
    return quantity > 0 && quantity <= minStockLevel;
  }

  /// Returns true if stock is healthy (above the low-stock limit for all sizes).
  bool get isInStock {
    if (quantity <= 0) return false;
    if (hasSizeVariants) {
      return lowStockSizes.isEmpty && outOfStockSizes.isEmpty;
    }
    return quantity > minStockLevel;
  }

  /// Whole days until expiry (negative if expired), or null if no expiry date.
  int? get daysToExpiry {
    if (expiryDate == null) return null;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final e = expiryDate!;
    return DateTime(e.year, e.month, e.day).difference(today).inDays;
  }

  bool get isExpired => (daysToExpiry ?? 1) < 0;
  bool get isExpiringSoon {
    final d = daysToExpiry;
    return d != null && d >= 0 && d <= 60;
  }

  /// True if the product needs the owner's attention (alerts).
  bool get needsAttention =>
      isOutOfStock || isLowStock || isExpiringSoon || isExpired;

  /// Brand, flavor and size in one line, e.g. "Optimum Nutrition · Chocolate · 2kg".
  String get detailsLine {
    final parts = <String>[
      if (brand.trim().isNotEmpty) brand.trim(),
      if (flavor != null && flavor!.trim().isNotEmpty) flavor!.trim(),
      if (!hasSizeVariants && size != null && size!.trim().isNotEmpty)
        size!.trim(),
    ];
    return parts.join(' · ');
  }

  /// Compact one-line summary of size quantities, e.g. "S: 5 · M: 10 · L: 8".
  String get sizeSummaryLine {
    if (!hasSizeVariants) return '';
    return sizeStock!.entries.map((e) => '${e.key}: ${e.value}').join(' · ');
  }

  /// Returns user-friendly status badge text.
  String get statusBadgeLabel {
    if (isOutOfStock) return 'Out of Stock (0)';
    if (isLowStock) return 'Low Stock ($quantity left)';
    return 'In Stock ($quantity)';
  }

  Map<String, dynamic> toJson() {
    final cleanBarcode = normalizeBarcode(barcode);
    final Map<String, int>? cleanSizes = hasSizeVariants
        ? Map<String, int>.from(sizeStock!)
        : null;
    return {
      'id': id,
      'name': name,
      'brand': brand,
      'category': category,
      'flavor': flavor,
      'size': size,
      'barcode': cleanBarcode.isEmpty ? null : cleanBarcode,
      'description': description,
      'imageUrl': imageUrl,
      'price': price,
      'purchasePrice': purchasePrice,
      'quantity': cleanSizes != null
          ? cleanSizes.values.fold<int>(0, (sum, q) => sum + q)
          : quantity,
      'minStockLevel': minStockLevel,
      'expiryDate': expiryDate?.toIso8601String(),
      'batchNumber': batchNumber,
      'sizeStock': ?cleanSizes,
    };
  }

  factory Product.fromJson(Map<String, dynamic> json) {
    final rawBarcode = normalizeBarcode(json['barcode']?.toString());
    Map<String, int>? parsedSizes;
    final rawSizes = json['sizeStock'];
    if (rawSizes is Map && rawSizes.isNotEmpty) {
      parsedSizes = <String, int>{};
      rawSizes.forEach((k, v) {
        final key = k.toString().trim();
        if (key.isNotEmpty) {
          parsedSizes![key] = (v as num?)?.toInt() ?? 0;
        }
      });
      if (parsedSizes.isEmpty) parsedSizes = null;
    }
    final rawQty = (json['quantity'] as num).toInt();
    final totalQty = parsedSizes != null
        ? parsedSizes.values.fold<int>(0, (sum, q) => sum + q)
        : rawQty;
    return Product(
      id: json['id'] as String,
      name: json['name'] as String,
      brand: (json['brand'] as String?) ?? '',
      category: json['category'] as String,
      flavor: json['flavor'] as String?,
      size: json['size'] as String?,
      barcode: rawBarcode.isEmpty ? null : rawBarcode,
      description: json['description'] as String?,
      imageUrl: json['imageUrl'] as String?,
      price: (json['price'] as num).toDouble(),
      purchasePrice: (json['purchasePrice'] as num?)?.toDouble(),
      quantity: totalQty,
      minStockLevel: (json['minStockLevel'] as num?)?.toInt() ?? 5,
      expiryDate: json['expiryDate'] != null
          ? DateTime.tryParse(json['expiryDate'] as String)
          : null,
      batchNumber: json['batchNumber'] as String?,
      sizeStock: parsedSizes,
    );
  }
}

/// One product line inside a sale (prices are saved at the time of sale).
class SaleItem {
  final String productId;
  final String name;
  final String details;
  final double unitPrice;
  final double? unitCost; // purchase price, used for profit reports
  final int quantity;
  final String category;
  final String? selectedSize;

  const SaleItem({
    required this.productId,
    required this.name,
    this.details = '',
    this.category = '',
    required this.unitPrice,
    this.unitCost,
    required this.quantity,
    this.selectedSize,
  });

  double get lineTotal => unitPrice * quantity;

  Map<String, dynamic> toJson() => {
        'productId': productId,
        'name': name,
        'details': details,
        'unitPrice': unitPrice,
        'unitCost': unitCost,
        'quantity': quantity,
        'category': category,
        if (selectedSize != null && selectedSize!.trim().isNotEmpty)
          'selectedSize': selectedSize!.trim(),
      };

  factory SaleItem.fromJson(Map<String, dynamic> json) => SaleItem(
        productId: json['productId'] as String,
        name: json['name'] as String,
        details: (json['details'] as String?) ?? '',
        unitPrice: (json['unitPrice'] as num).toDouble(),
        unitCost: (json['unitCost'] as num?)?.toDouble(),
        quantity: (json['quantity'] as num).toInt(),
        category: (json['category'] as String?) ?? '',
        selectedSize: json['selectedSize'] as String?,
      );
}

/// A confirmed sale (receipt).
class Sale {
  final String id;
  final int number;
  final DateTime date;
  final List<SaleItem> items;
  final double discountPercent;
  final String? paymentMethod;

  const Sale({
    required this.id,
    required this.number,
    required this.date,
    required this.items,
    this.discountPercent = 0,
    this.paymentMethod,
  });

  double get subtotal => items.fold<double>(0, (sum, i) => sum + i.lineTotal);
  double get discountAmount =>
      (subtotal * discountPercent / 100).roundToDouble();
  double get total => subtotal - discountAmount;
  int get itemCount => items.fold<int>(0, (sum, i) => sum + i.quantity);

  Map<String, dynamic> toJson() => {
        'id': id,
        'number': number,
        'date': date.toIso8601String(),
        'discountPercent': discountPercent,
        if (paymentMethod != null && paymentMethod!.trim().isNotEmpty)
          'paymentMethod': paymentMethod!.trim(),
        'items': items.map((i) => i.toJson()).toList(),
      };

  factory Sale.fromJson(Map<String, dynamic> json) => Sale(
        id: json['id'] as String,
        number: (json['number'] as num).toInt(),
        date: DateTime.parse(json['date'] as String),
        discountPercent: (json['discountPercent'] as num?)?.toDouble() ?? 0,
        paymentMethod: json['paymentMethod'] as String?,
        items: (json['items'] as List<dynamic>)
            .map((e) => SaleItem.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

/// Violet Pop dark theme. All screens read their colors from here.
/// (Old Sage-style names are kept so every widget picks up the new look.)
class AppColors {
  // Brand Primary & Accents
  static const Color primarySage = Color(0xFF8E7CFF); // main purple
  static const Color primarySageDark = Color(0xFFC4BAFF); // light purple text
  static const Color lightGreenAccent = Color(0xFF2A2152); // purple tint bg
  static const Color primarySageTint = Color(0xFF4A3C94); // purple tint border
  static const Color secondaryPink = Color(0xFFFF5C9D); // second accent
  static const Color onAccent = Color(0xFF120B2E); // text on bright colors

  // Surfaces & Backgrounds
  static const Color backgroundCream = Color(0xFF100B22); // app background
  static const Color surfaceWhite = Color(0xFF1B1535); // cards
  static const Color surfaceCreamLight = Color(0xFF241C45); // raised surfaces
  static const Color borderSubtle = Color(0xFF2E2552);

  // Typography
  static const Color textCharcoal = Color(0xFFF0ECFF); // main text
  static const Color textMuted = Color(0xFF9188B8);
  static const Color textSubtle = Color(0xFF6E6596);

  // Status & Feedback Indicators
  static const Color successGreen = Color(0xFF34D399); // Healthy stock
  static const Color successGreenLight = Color(0xFF123D33);
  static const Color warningAmber = Color(0xFFFFB84D); // Low-stock warning
  static const Color warningAmberLight = Color(0xFF3D2E12);
  static const Color errorRed = Color(0xFFFF5C6C); // Out of stock & errors
  static const Color errorRedLight = Color(0xFF3D1822);
  static const Color pinkLight = Color(0xFF3D1A33);
}

/// Root widget of the Smart Inventory Management Application.
/// Fully themed with Material 3 and the Violet Pop dark palette.
class SmartInventoryApp extends StatelessWidget {
  const SmartInventoryApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'StockPilot',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: AppColors.backgroundCream,
        textTheme: GoogleFonts.poppinsTextTheme(ThemeData.dark().textTheme).apply(
          bodyColor: AppColors.textCharcoal,
          displayColor: AppColors.textCharcoal,
        ),
        colorScheme: ColorScheme.dark(
          primary: AppColors.primarySage,
          onPrimary: AppColors.onAccent,
          secondary: AppColors.secondaryPink,
          onSecondary: AppColors.onAccent,
          primaryContainer: AppColors.lightGreenAccent,
          onPrimaryContainer: AppColors.primarySageDark,
          surface: AppColors.surfaceWhite,
          onSurface: AppColors.textCharcoal,
          surfaceContainerLowest: AppColors.surfaceWhite,
          surfaceContainerLow: AppColors.surfaceCreamLight,
          error: AppColors.errorRed,
          onError: AppColors.onAccent,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          foregroundColor: AppColors.textCharcoal,
          elevation: 0,
          centerTitle: false,
          titleTextStyle: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.textCharcoal,
            letterSpacing: -0.2,
          ),
        ),
        cardTheme: CardThemeData(
          color: AppColors.surfaceWhite,
          elevation: 3,
          shadowColor: Colors.black.withAlpha(75),
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: AppColors.borderSubtle, width: 1),
          ),
        ),
        navigationBarTheme: NavigationBarThemeData(
          height: 66,
          backgroundColor: AppColors.surfaceWhite,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          indicatorColor: AppColors.lightGreenAccent,
          indicatorShape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          labelTextStyle: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppColors.primarySage,
              );
            }
            return const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: AppColors.textMuted,
            );
          }),
          iconTheme: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return const IconThemeData(
                color: AppColors.primarySage,
                size: 22,
              );
            }
            return const IconThemeData(
              color: AppColors.textMuted,
              size: 22,
            );
          }),
        ),
        dialogTheme: DialogThemeData(
          backgroundColor: AppColors.surfaceWhite,
          surfaceTintColor: Colors.transparent,
          elevation: 8,
          shadowColor: Colors.black.withAlpha(120),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: AppColors.borderSubtle),
          ),
          titleTextStyle: const TextStyle(
            color: AppColors.textCharcoal,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
          contentTextStyle: const TextStyle(
            color: AppColors.textMuted,
            fontSize: 14,
          ),
        ),
        bottomSheetTheme: const BottomSheetThemeData(
          backgroundColor: AppColors.surfaceWhite,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
        ),
        popupMenuTheme: PopupMenuThemeData(
          color: AppColors.surfaceCreamLight,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: AppColors.borderSubtle),
          ),
        ),
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          backgroundColor: AppColors.primarySage,
          foregroundColor: AppColors.onAccent,
          elevation: 4,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(16)),
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primarySage,
            foregroundColor: AppColors.onAccent,
            elevation: 0,
            minimumSize: const Size(0, 48),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            textStyle: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.1,
            ),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.textCharcoal,
            backgroundColor: AppColors.surfaceCreamLight.withAlpha(90),
            side: const BorderSide(color: AppColors.primarySageTint, width: 1.2),
            minimumSize: const Size(0, 48),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            textStyle: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.1,
            ),
          ),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            foregroundColor: AppColors.primarySage,
            minimumSize: const Size(0, 44),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            textStyle: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: AppColors.surfaceCreamLight,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: AppColors.borderSubtle),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: AppColors.borderSubtle),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: AppColors.primarySage, width: 1.8),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: AppColors.errorRed, width: 1.2),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: AppColors.errorRed, width: 1.8),
          ),
          labelStyle: const TextStyle(color: AppColors.textMuted, fontSize: 13),
          hintStyle: const TextStyle(color: AppColors.textSubtle, fontSize: 13),
          prefixIconColor: AppColors.textMuted,
          suffixIconColor: AppColors.primarySage,
        ),
        snackBarTheme: SnackBarThemeData(
          backgroundColor: AppColors.surfaceCreamLight,
          contentTextStyle: const TextStyle(color: AppColors.textCharcoal),
          actionTextColor: AppColors.primarySageDark,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      home: const SplashScreen(),
    );
  }
}

/// The main navigation screen hosting the bottom navigation bar.
/// Products and sales now come live from Firestore (per signed-in user).
class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen>
    with SingleTickerProviderStateMixin {
  int _selectedIndex = 0;
  bool _sidebarExpanded = true;

  // Short fade/slide when switching tabs (tab states are kept).
  late final AnimationController _tabAnim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260),
    value: 1,
  );
  late final Animation<double> _tabCurve =
      CurvedAnimation(parent: _tabAnim, curve: Curves.easeOut);
  late final Animation<double> _tabFade =
      Tween<double>(begin: 0.25, end: 1).animate(_tabCurve);
  late final Animation<Offset> _tabSlide =
      Tween<Offset>(begin: const Offset(0, 0.02), end: Offset.zero)
          .animate(_tabCurve);

  void _selectTab(int index) {
    if (index == _selectedIndex) return;
    setState(() => _selectedIndex = index);
    _tabAnim.forward(from: 0);
  }

  @override
  void dispose() {
    _productsSub?.cancel();
    _salesSub?.cancel();
    _profileSub?.cancel();
    _tabAnim.dispose();
    super.dispose();
  }

  // Live data from Firestore. A new account starts with empty lists.
  List<Product> _products = [];
  List<Sale> _sales = []; // newest first
  Map<String, dynamic>? _shopProfile;
  StreamSubscription<List<Product>>? _productsSub;
  StreamSubscription<List<Sale>>? _salesSub;
  StreamSubscription<Map<String, dynamic>?>? _profileSub;
  bool _loading = true;
  String? _loadError;
  String? _lastCategory;

  final List<String> _titles = const [
    'StockPilot',
    'Inventory Catalog',
    'Sales & Orders',
    'Analytics & Reports',
  ];

  String get _shopName {
    final name = (_shopProfile?['shopName'] as String?)?.trim() ?? '';
    return name.isNotEmpty ? name : 'My Business';
  }

  String get _ownerName =>
      (_shopProfile?['ownerName'] as String?)?.trim() ?? '';

  String get _businessType =>
      (_shopProfile?['businessType'] as String?)?.trim() ?? '';

  String get _accountEmail =>
      AuthService.currentUser?.email ??
      ((_shopProfile?['email'] as String?)?.trim() ?? '');

  bool get _hasProfile =>
      ((_shopProfile?['shopName'] as String?)?.trim() ?? '').isNotEmpty;

  List<String> get _categories =>
      resolveBusinessCategories(_shopProfile, _products);

  @override
  void initState() {
    super.initState();
    _profileSub = AuthService.profileStream(AuthService.currentUser?.uid).listen(
      (profile) {
        if (!mounted) return;
        setState(() => _shopProfile = profile);
      },
      onError: (e) => debugPrint('Profile stream error: $e'),
    );
    _productsSub = InventoryRepository.watchProducts().listen(
      (list) {
        if (!mounted) return;
        setState(() {
          _products = list;
          _loading = false;
          _loadError = null;
        });
      },
      onError: (e) {
        if (!mounted) return;
        setState(() {
          _loading = false;
          _loadError = 'Could not load your data. Check your internet.';
        });
      },
    );
    _salesSub = InventoryRepository.watchSales().listen(
      (list) {
        if (!mounted) return;
        setState(() => _sales = list);
      },
      onError: (e) => debugPrint('Sales stream error: $e'),
    );
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  /// Demo helper: adds about 20 sales over the last 7 days.
  /// Stock is NOT changed (these are past sales for demo purposes).
  void _loadSampleSales() {
    if (_products.isEmpty) {
      _toast('Add some products first.');
      return;
    }
    final rnd = math.Random(7);
    final now = DateTime.now();
    var number = _sales.isEmpty ? 0 : _sales.first.number;
    final created = <Sale>[]; // oldest first

    for (var daysAgo = 6; daysAgo >= 0; daysAgo--) {
      final count = daysAgo == 0 ? 3 + rnd.nextInt(2) : 2 + rnd.nextInt(3);
      for (var k = 0; k < count; k++) {
        final lines = 1 + rnd.nextInt(3);
        final used = <int>{};
        final items = <SaleItem>[];
        for (var l = 0; l < lines; l++) {
          // Skewed pick so some products sell more than others.
          final idx =
              (rnd.nextDouble() * rnd.nextDouble() * _products.length).floor();
          if (!used.add(idx)) continue;
          final p = _products[idx];
          items.add(
            SaleItem(
              productId: p.id,
              name: p.name,
              details: p.detailsLine,
              category: p.category,
              unitPrice: p.price,
              unitCost: p.purchasePrice,
              quantity: 1 + rnd.nextInt(2),
            ),
          );
        }
        if (items.isEmpty) continue;
        var date = DateTime(
          now.year,
          now.month,
          now.day - daysAgo,
          10 + rnd.nextInt(10),
          rnd.nextInt(60),
        );
        if (date.isAfter(now)) {
          date = now.subtract(Duration(minutes: 5 + rnd.nextInt(120)));
        }
        number++;
        created.add(
          Sale(
            id: 'demo-${date.millisecondsSinceEpoch}-$number',
            number: number,
            date: date,
            items: items,
            discountPercent: rnd.nextInt(5) == 0 ? 10 : 0,
          ),
        );
      }
    }

    InventoryRepository.addSales(created);
    _toast('Loaded ${created.length} sample sales (stock not changed).');
  }

  Future<void> _clearSales() async {
    await InventoryRepository.clearSales();
    if (!mounted) return;
    _toast('Sales history cleared.');
  }

  /// Shows a non-dismissible loading dialog while Firestore batch ops run.
  Future<T> _runWithLoading<T>(
    String message,
    Future<T> Function() action,
  ) async {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => PopScope(
        canPop: false,
        child: AlertDialog(
          backgroundColor: AppColors.surfaceWhite,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: SaasStyle.border),
          ),
          content: Row(
            children: [
              const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: AppColors.primarySage,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: AppColors.textCharcoal,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    try {
      return await action();
    } finally {
      if (mounted && Navigator.of(context, rootNavigator: true).canPop()) {
        Navigator.of(context, rootNavigator: true).pop();
      }
    }
  }

  /// One-click demo dataset generator strictly scoped to the signed-in business.
  Future<void> _loadDemoDataset() async {
    if (DemoDataService.hasDemoData(_products, _sales)) {
      _toast(
        'Sample data is already loaded. Use "Remove Sample Data" first if you want to reload it.',
      );
      return;
    }

    final kind = DemoDataService.resolveBusinessKind(
      businessType: _businessType,
      shopName: _shopName,
      categories: _categories,
    );
    final previewCount = DemoDataService.buildSampleProducts(
      businessType: _businessType,
      shopName: _shopName,
      categories: _categories,
      kindOverride: kind,
    ).length;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        backgroundColor: AppColors.surfaceWhite,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: SaasStyle.border),
        ),
        title: const Row(
          children: [
            Icon(Icons.auto_awesome_rounded, color: AppColors.primarySage),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Load Sample Data?',
                style: TextStyle(
                  color: AppColors.textCharcoal,
                  fontWeight: FontWeight.w700,
                  fontSize: 18,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          'This will add a complete ${kind.label} demo dataset to "$_shopName":\n\n'
          '• $previewCount realistic products in PKR with unique demo barcodes\n'
          '• Healthy, low-stock, and out-of-stock items (plus expiry alerts where applicable)\n'
          '• 18 completed sales over the last 14 days with mixed payment methods\n'
          '• Automatic Dashboard, Reports, and Stock Alerts\n\n'
          'Your existing real products and sales will not be modified. You can remove only the demo records anytime using "Remove Sample Data".',
          style: const TextStyle(
            fontSize: 13.5,
            height: 1.45,
            color: AppColors.textMuted,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text(
              'Cancel',
              style: TextStyle(color: AppColors.textMuted),
            ),
          ),
          ElevatedButton.icon(
            onPressed: () => Navigator.pop(ctx, true),
            icon: const Icon(Icons.download_done_rounded, size: 18),
            label: const Text('Load Demo Data'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      final result = await _runWithLoading(
        'Adding sample products and sales...',
        InventoryRepository.loadDemoData,
      );
      if (!mounted) return;
      if (result.alreadyLoaded) {
        _toast(
          'Sample data is already loaded. Use "Remove Sample Data" to reset it.',
        );
      } else {
        _toast(
          'Added ${result.productsAdded} ${result.businessKindLabel} sample products and ${result.salesAdded} sample sales for "$_shopName".',
        );
      }
    } catch (e) {
      debugPrint('Load demo data error: $e');
      if (mounted) {
        _toast('Could not load sample data. Check your internet and try again.');
      }
    }
  }

  /// Removes ONLY demo products & sales generated by DemoDataService.
  Future<void> _removeDemoDataset() async {
    if (!DemoDataService.hasDemoData(_products, _sales)) {
      _toast('No sample data found in this business.');
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        backgroundColor: AppColors.surfaceWhite,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: SaasStyle.border),
        ),
        title: const Row(
          children: [
            Icon(Icons.delete_outline_rounded, color: AppColors.errorRed),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Remove Sample Data?',
                style: TextStyle(
                  color: AppColors.textCharcoal,
                  fontWeight: FontWeight.w700,
                  fontSize: 18,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          'Only demo products and sales added by the StockPilot demo generator will be removed from "$_shopName". Your real products and sales will remain completely untouched.',
          style: const TextStyle(
            fontSize: 13.5,
            height: 1.45,
            color: AppColors.textMuted,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text(
              'Cancel',
              style: TextStyle(color: AppColors.textMuted),
            ),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.errorRed,
              foregroundColor: AppColors.onAccent,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            icon: const Icon(Icons.delete_outline_rounded, size: 18),
            label: const Text('Remove Demo Data'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      final result = await _runWithLoading(
        'Removing sample data...',
        InventoryRepository.removeDemoData,
      );
      if (!mounted) return;
      _toast(
        'Removed ${result.productsRemoved} sample products and ${result.salesRemoved} sample sales.',
      );
    } catch (e) {
      debugPrint('Remove demo data error: $e');
      if (mounted) {
        _toast(
          'Could not remove sample data. Check your internet and try again.',
        );
      }
    }
  }

  /// Records a confirmed sale with a Firestore transaction (stock is checked,
  /// then the sale and the stock change are saved together).
  Future<Sale> _recordSale(List<SaleItem> items, double discountPercent) {
    return InventoryRepository.recordSale(items, discountPercent);
  }

  Future<void> _restockProduct(
    Product p,
    int added,
    DateTime? newExpiry, {
    String? size,
  }) async {
    try {
      await InventoryRepository.restock(
        p.id,
        added,
        newExpiry,
        size: size,
      );
      if (!mounted) return;
      if (size != null && size.trim().isNotEmpty && p.hasSizeVariants) {
        final newSizeQty = p.stockForSize(size) + added;
        _toast(
          'Restocked "${p.name}" (Size $size): +$added (Size $size now $newSizeQty, total ${p.quantity + added})',
        );
      } else {
        _toast('Restocked "${p.name}": +$added (now ${p.quantity + added})');
      }
    } catch (_) {
      if (mounted) _toast('Could not restock. Check your internet.');
    }
  }

  void _openAlerts() {
    Navigator.of(context)
        .push(
          MaterialPageRoute(
            builder: (_) => StreamBuilder<List<Product>>(
              stream: InventoryRepository.watchProducts(),
              initialData: _products,
              builder: (context, snap) => AlertsScreen(
                products: snap.data ?? _products,
                onRestock: _restockProduct,
              ),
            ),
          ),
        )
        .then((_) {
      if (mounted) setState(() {});
    });
  }

  void _addProduct(Product newProduct) {
    setState(() => _lastCategory = newProduct.category);
    InventoryRepository.saveProduct(newProduct).catchError((_) {
      if (mounted) _toast('Could not save the product. Check your internet.');
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Product "${newProduct.name}" added successfully.'),
        action: SnackBarAction(
          label: 'Add another',
          onPressed: () => _openProductFormDialog(),
        ),
      ),
    );
  }

  void _updateProduct(Product updatedProduct) {
    InventoryRepository.saveProduct(updatedProduct).catchError((_) {
      if (mounted) _toast('Could not save the changes. Check your internet.');
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Product "${updatedProduct.name}" updated successfully.'),
      ),
    );
  }

  void _deleteProduct(String id) {
    final index = _products.indexWhere((p) => p.id == id);
    if (index == -1) return;
    final item = _products[index];
    // Remove it from the screen right away (a swiped row must disappear).
    setState(() => _products.removeAt(index));
    InventoryRepository.deleteProduct(id).catchError((_) {
      if (mounted) _toast('Could not delete. Check your internet.');
    });
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text('"${item.name}" deleted.'),
          duration: const Duration(seconds: 5),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () {
              setState(() {
                final at = index > _products.length ? _products.length : index;
                _products.insert(at, item);
              });
              InventoryRepository.saveProduct(item);
            },
          ),
        ),
      );
  }

  void _confirmSignOut() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        backgroundColor: AppColors.surfaceWhite,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Log out of $_shopName?',
          style: const TextStyle(
            color: AppColors.textCharcoal,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Text(
          _accountEmail.isNotEmpty
              ? 'Signed in as $_accountEmail. Your cloud data stays safely saved.'
              : 'Your cloud data stays safely saved.',
          style: const TextStyle(color: AppColors.textMuted, fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel',
                style: TextStyle(color: AppColors.textMuted)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.errorRed,
              foregroundColor: AppColors.onAccent,
            ),
            onPressed: () {
              Navigator.pop(ctx);
              AuthService.signOut();
            },
            child: const Text('Log out'),
          ),
        ],
      ),
    );
  }

  void _openBusinessProfile() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceCreamLight,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => _BusinessProfileSheet(
        initialShopName: _hasProfile ? _shopName : '',
        initialOwnerName: _ownerName,
        initialBusinessType: _businessType,
        initialCategories: _categories,
        email: _accountEmail,
        onSaved: (name) => _toast('Updated profile for "$name".'),
        onLogout: _confirmSignOut,
      ),
    );
  }

  Product? _findDuplicateBarcode(String barcode, {String? excludeId}) {
    final normalized = normalizeBarcode(barcode).toLowerCase();
    if (normalized.isEmpty) return null;
    for (final p in _products) {
      if (excludeId != null && p.id == excludeId) continue;
      if (normalizeBarcode(p.barcode).toLowerCase() == normalized) {
        return p;
      }
    }
    return null;
  }

  Future<void> _scanProduct() async {
    final outcome = await Navigator.of(context).push<ScannerOutcome>(
      MaterialPageRoute(builder: (_) => const BarcodeScannerScreen()),
    );
    if (!mounted || outcome == null) return;
    if (outcome.manualEntry) {
      _openProductFormDialog();
      return;
    }

    final code = normalizeBarcode(outcome.code);
    if (code.isEmpty) return;

    // 1) Prevent duplicate barcodes within the same business workspace.
    Product? duplicate = _findDuplicateBarcode(code);
    if (duplicate == null) {
      try {
        duplicate = await InventoryRepository.findByBarcode(code);
      } catch (e) {
        debugPrint('Barcode duplicate check error: $e');
      }
    }
    if (!mounted) return;
    if (duplicate != null) {
      await _showDuplicateBarcodeDialog(duplicate, code);
      return;
    }

    // 2) Fetch product metadata online with a clear loading dialog.
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => PopScope(
        canPop: false,
        child: AlertDialog(
          backgroundColor: AppColors.surfaceWhite,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          content: Row(
            children: [
              const CircularProgressIndicator(color: AppColors.primarySage),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Looking up product...',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: AppColors.textCharcoal,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      code,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );

    final result = await BarcodeLookupService.lookup(
      code,
      availableCategories: _categories,
    );
    if (!mounted) return;
    Navigator.of(context, rootNavigator: true).pop(); // close loader

    if (result.found) {
      _openProductFormDialog(scannedPrefill: result);
      return;
    }

    // 3) Not found / offline fallback -> message + manual entry with barcode filled.
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        backgroundColor: AppColors.surfaceWhite,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.search_off_rounded, color: AppColors.warningAmber),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Product not found',
                style: TextStyle(
                  color: AppColors.textCharcoal,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          result.errorMessage ??
              'No product details were found online for barcode "$code". You can enter the product manually with this barcode saved.',
          style: const TextStyle(color: AppColors.textMuted, fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _scanProduct();
            },
            child: const Text('Scan again'),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.pop(ctx);
              _openProductFormDialog(initialBarcode: code);
            },
            icon: const Icon(Icons.edit_note, size: 18),
            label: const Text('Add manually'),
          ),
        ],
      ),
    );
  }

  Future<void> _showDuplicateBarcodeDialog(Product existing, String code) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        backgroundColor: AppColors.surfaceWhite,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: AppColors.warningAmber),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Duplicate barcode',
                style: TextStyle(
                  color: AppColors.textCharcoal,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Barcode "$code" already exists in $_shopName:',
              style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
            ),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surfaceCreamLight,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.borderSubtle),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    existing.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.textCharcoal,
                    ),
                  ),
                  if (existing.detailsLine.isNotEmpty)
                    Text(
                      existing.detailsLine,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
                    ),
                  const SizedBox(height: 4),
                  Text(
                    '${rs(existing.price)} · ${existing.quantity} in stock',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primarySageDark,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'Cancel',
              style: TextStyle(color: AppColors.textMuted),
            ),
          ),
          OutlinedButton(
            onPressed: () {
              Navigator.pop(ctx);
              showRestockSheet(
                context,
                existing,
                (added, expiry, {size}) =>
                    _restockProduct(existing, added, expiry, size: size),
              );
            },
            child: const Text('Restock'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              _openProductFormDialog(productToEdit: existing);
            },
            child: const Text('Edit'),
          ),
        ],
      ),
    );
  }

  void _openProductFormDialog({
    Product? productToEdit,
    BarcodeLookupResult? scannedPrefill,
    String? initialBarcode,
  }) {
    final allowSizes =
        isClothingBusiness(_businessType, _categories) ||
            (productToEdit?.hasSizeVariants ?? false);
    showDialog(
      context: context,
      builder: (ctx) => _keyboardAwareDialog(
        ctx,
        ProductFormDialog(
          existingProduct: productToEdit,
          scannedPrefill: scannedPrefill,
          initialBarcode: initialBarcode,
          defaultCategory: _lastCategory,
          availableCategories: _categories,
          allowSizeVariants: allowSizes,
          findDuplicateBarcode: _findDuplicateBarcode,
          onSave: (product) {
            if (productToEdit == null) {
              _addProduct(product);
            } else {
              _updateProduct(product);
            }
          },
        ),
      ),
    );
  }

  Widget _navItemTile({
    required int index,
    required IconData icon,
    required IconData selectedIcon,
    required String label,
    required bool expanded,
  }) {
    final selected = _selectedIndex == index;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      child: Material(
        color: selected ? AppColors.lightGreenAccent : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => _selectTab(index),
          child: Container(
            constraints: const BoxConstraints(minHeight: 46),
            padding: EdgeInsets.symmetric(
              horizontal: expanded ? 12 : 0,
              vertical: 10,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: selected
                    ? AppColors.primarySageTint
                    : Colors.transparent,
              ),
            ),
            child: expanded
                ? Row(
                    children: [
                      Icon(
                        selected ? selectedIcon : icon,
                        size: 20,
                        color: selected
                            ? AppColors.primarySage
                            : AppColors.textMuted,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight:
                                selected ? FontWeight.w700 : FontWeight.w500,
                            color: selected
                                ? AppColors.textCharcoal
                                : AppColors.textMuted,
                          ),
                        ),
                      ),
                      if (selected)
                        Container(
                          width: 6,
                          height: 6,
                          decoration: const BoxDecoration(
                            color: AppColors.secondaryPink,
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  )
                : Tooltip(
                    message: label,
                    child: Center(
                      child: Icon(
                        selected ? selectedIcon : icon,
                        size: 22,
                        color: selected
                            ? AppColors.primarySage
                            : AppColors.textMuted,
                      ),
                    ),
                  ),
          ),
        ),
      ),
    );
  }

  Widget _sidebarSectionLabel(String label, bool expanded) {
    if (!expanded) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        child: Divider(height: 1, color: AppColors.borderSubtle),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 14, 14, 6),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.0,
          color: AppColors.textSubtle,
        ),
      ),
    );
  }

  Widget _buildSidebar(bool wideDesktop) {
    final targetExpanded = wideDesktop && _sidebarExpanded;
    final alerts = alertCount(_products);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
      width: targetExpanded ? 248 : 76,
      decoration: const BoxDecoration(
        color: AppColors.surfaceWhite,
        border: Border(right: BorderSide(color: AppColors.borderSubtle)),
      ),
      child: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final expanded = targetExpanded && constraints.maxWidth >= 200;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    expanded ? 16 : 12,
                    16,
                    expanded ? 10 : 12,
                    12,
                  ),
                  child: expanded
                      ? Row(
                          children: [
                            const Expanded(
                              child: StockPilotMark(size: 32, showText: true),
                            ),
                            if (wideDesktop) ...[
                              const SizedBox(width: 4),
                              IconButton(
                                tooltip: 'Collapse sidebar',
                                constraints: const BoxConstraints.tightFor(
                                  width: 36,
                                  height: 36,
                                ),
                                padding: EdgeInsets.zero,
                                icon: const Icon(
                                  Icons.menu_open_rounded,
                                  size: 20,
                                  color: AppColors.textMuted,
                                ),
                                onPressed: () => setState(
                                    () => _sidebarExpanded = false),
                              ),
                            ],
                          ],
                        )
                      : Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const StockPilotMark(size: 34, showText: false),
                            if (wideDesktop) ...[
                              const SizedBox(height: 8),
                              IconButton(
                                tooltip: 'Expand sidebar',
                                constraints: const BoxConstraints.tightFor(
                                  width: 36,
                                  height: 36,
                                ),
                                padding: EdgeInsets.zero,
                                icon: const Icon(
                                  Icons.chevron_right_rounded,
                                  size: 20,
                                  color: AppColors.textMuted,
                                ),
                                onPressed: () =>
                                    setState(() => _sidebarExpanded = true),
                              ),
                            ],
                          ],
                        ),
                ),

                // Active business badge
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Material(
                    color: AppColors.surfaceCreamLight,
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: _openBusinessProfile,
                      child: Container(
                        padding: EdgeInsets.all(expanded ? 12 : 10),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.borderSubtle),
                        ),
                        child: expanded
                            ? Row(
                                children: [
                                  const Icon(Icons.storefront_outlined,
                                      size: 18, color: AppColors.primarySage),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          _shopName,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.textCharcoal,
                                          ),
                                        ),
                                        if (_businessType.isNotEmpty)
                                          Text(
                                            _businessType,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 11,
                                              color: AppColors.textMuted,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                  const Icon(Icons.tune_rounded,
                                      size: 16, color: AppColors.textMuted),
                                ],
                              )
                            : Tooltip(
                                message: '$_shopName · Business profile',
                                child: const Center(
                                  child: Icon(Icons.storefront_outlined,
                                      size: 20, color: AppColors.primarySage),
                                ),
                              ),
                      ),
                    ),
                  ),
                ),

                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    children: [
                      _sidebarSectionLabel('OPERATIONS', expanded),
                      _navItemTile(
                        index: 0,
                        icon: Icons.dashboard_outlined,
                        selectedIcon: Icons.dashboard_rounded,
                        label: 'Dashboard',
                        expanded: expanded,
                      ),
                      _navItemTile(
                        index: 1,
                        icon: Icons.inventory_2_outlined,
                        selectedIcon: Icons.inventory_2_rounded,
                        label: 'Inventory',
                        expanded: expanded,
                      ),
                      _navItemTile(
                        index: 2,
                        icon: Icons.point_of_sale_outlined,
                        selectedIcon: Icons.point_of_sale_rounded,
                        label: 'Sales & POS',
                        expanded: expanded,
                      ),
                      _sidebarSectionLabel('INSIGHTS', expanded),
                      _navItemTile(
                        index: 3,
                        icon: Icons.bar_chart_outlined,
                        selectedIcon: Icons.bar_chart_rounded,
                        label: 'Reports',
                        expanded: expanded,
                      ),
                      _sidebarSectionLabel('WORKSPACE', expanded),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 3),
                        child: Material(
                          color: Colors.transparent,
                          borderRadius: BorderRadius.circular(14),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: _openAlerts,
                            child: Container(
                              constraints: const BoxConstraints(minHeight: 46),
                              padding: EdgeInsets.symmetric(
                                horizontal: expanded ? 12 : 0,
                                vertical: 10,
                              ),
                              child: expanded
                                  ? Row(
                                      children: [
                                        const Icon(
                                            Icons.notifications_outlined,
                                            size: 20,
                                            color: AppColors.textMuted),
                                        const SizedBox(width: 12),
                                        const Expanded(
                                          child: Text(
                                            'Stock Alerts',
                                            style: TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w500,
                                              color: AppColors.textMuted,
                                            ),
                                          ),
                                        ),
                                        if (alerts > 0)
                                          SaasStatusBadge(
                                            label: '$alerts',
                                            backgroundColor:
                                                AppColors.errorRedLight,
                                            foregroundColor: AppColors.errorRed,
                                          ),
                                      ],
                                    )
                                  : Tooltip(
                                      message: 'Stock Alerts ($alerts)',
                                      child: Center(
                                        child: Badge(
                                          isLabelVisible: alerts > 0,
                                          label: Text('$alerts'),
                                          backgroundColor: AppColors.errorRed,
                                          textColor: AppColors.onAccent,
                                          child: const Icon(
                                            Icons.notifications_outlined,
                                            size: 22,
                                            color: AppColors.textMuted,
                                          ),
                                        ),
                                      ),
                                    ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Account footer
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: const BoxDecoration(
                    border:
                        Border(top: BorderSide(color: AppColors.borderSubtle)),
                  ),
                  child: expanded
                      ? Row(
                          children: [
                            CircleAvatar(
                              radius: 17,
                              backgroundColor: AppColors.lightGreenAccent,
                              child: Text(
                                (_ownerName.isNotEmpty
                                        ? _ownerName[0]
                                        : _shopName[0])
                                    .toUpperCase(),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primarySage,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _ownerName.isNotEmpty
                                        ? _ownerName
                                        : _shopName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textCharcoal,
                                    ),
                                  ),
                                  if (_accountEmail.isNotEmpty)
                                    Text(
                                      _accountEmail,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 10,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: 'Log out',
                              icon: const Icon(Icons.logout_rounded,
                                  size: 18, color: AppColors.textMuted),
                              onPressed: _confirmSignOut,
                            ),
                          ],
                        )
                      : Tooltip(
                          message: 'Log out',
                          child: IconButton(
                            icon: const Icon(Icons.logout_rounded,
                                size: 20, color: AppColors.textMuted),
                            onPressed: _confirmSignOut,
                          ),
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        backgroundColor: AppColors.backgroundCream,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: AppColors.primarySage),
              SizedBox(height: 14),
              Text(
                'Loading workspace...',
                style: TextStyle(fontSize: 13, color: AppColors.textMuted),
              ),
            ],
          ),
        ),
      );
    }
    if (_loadError != null) {
      return Scaffold(
        backgroundColor: AppColors.backgroundCream,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 380),
              child: SaasEmptyState(
                icon: Icons.cloud_off_rounded,
                title: 'Connection error',
                message: _loadError!,
                action: OutlinedButton.icon(
                  onPressed: () => AuthService.signOut(),
                  icon: const Icon(Icons.logout, size: 18),
                  label: const Text('Log out'),
                ),
              ),
            ),
          ),
        ),
      );
    }

    final width = MediaQuery.sizeOf(context).width;
    final isDesktop = width >= 760;
    final isWideDesktop = width >= 1040;

    final pages = IndexedStack(
      index: _selectedIndex,
      children: [
        DashboardView(
          products: _products,
          shopName: _shopName,
          ownerName: _ownerName,
          businessType: _businessType,
          hasProfile: _hasProfile,
          onEditBusiness: _openBusinessProfile,
          onAddProductPressed: () => _openProductFormDialog(),
          onScanProduct: _scanProduct,
          onOpenAlerts: _openAlerts,
          onOpenInventory: () => _selectTab(1),
          sales: _sales,
          onNewSale: () => _selectTab(2),
          onRestock: (p) => showRestockSheet(
            context,
            p,
            (added, expiry, {size}) =>
                _restockProduct(p, added, expiry, size: size),
          ),
        ),
        InventoryView(
          products: _products,
          categories: _categories,
          onAddProduct: () => _openProductFormDialog(),
          onScanProduct: _scanProduct,
          onEditProduct: (p) => _openProductFormDialog(productToEdit: p),
          onDeleteProduct: _deleteProduct,
        ),
        SalesView(
          products: _products,
          sales: _sales,
          shopName: _shopName,
          categories: _categories,
          onConfirmSale: _recordSale,
          onLoadSamples: _loadSampleSales,
          onLoadDemoData: _loadDemoDataset,
          onRemoveDemoData: _removeDemoDataset,
          onClearSales: _clearSales,
        ),
        ReportsView(products: _products, sales: _sales),
      ],
    );

    final animatedBody = FadeTransition(
      opacity: _tabFade,
      child: SlideTransition(
        position: _tabSlide,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: isDesktop ? 1240 : double.infinity,
            ),
            child: pages,
          ),
        ),
      ),
    );

    return Scaffold(
      appBar: isDesktop
          ? null
          : AppBar(
              toolbarHeight: 62,
              titleSpacing: 16,
              title: _selectedIndex == 0
                  ? const StockPilotMark(size: 32, showText: true)
                  : Text(_titles[_selectedIndex]),
              actions: [
                IconButton(
                  tooltip: 'Business profile',
                  icon: const Icon(Icons.storefront_outlined),
                  onPressed: _openBusinessProfile,
                ),
                IconButton(
                  tooltip: 'Alerts',
                  onPressed: _openAlerts,
                  icon: Badge(
                    isLabelVisible: alertCount(_products) > 0,
                    label: Text('${alertCount(_products)}'),
                    backgroundColor: AppColors.errorRed,
                    textColor: AppColors.onAccent,
                    child: const Icon(Icons.notifications_outlined),
                  ),
                ),
                IconButton(
                  tooltip: 'Log out',
                  icon: const Icon(Icons.logout_rounded),
                  onPressed: _confirmSignOut,
                ),
                const SizedBox(width: 4),
              ],
            ),
      body: FloatingBackground(
        child: isDesktop
            ? Row(
                children: [
                  _buildSidebar(isWideDesktop),
                  Expanded(
                    child: SafeArea(
                      left: false,
                      child: Column(
                        children: [
                          // Clean desktop top bar
                          Container(
                            height: 62,
                            padding: const EdgeInsets.symmetric(horizontal: 24),
                            decoration: const BoxDecoration(
                              border: Border(
                                bottom:
                                    BorderSide(color: AppColors.borderSubtle),
                              ),
                            ),
                            child: Row(
                              children: [
                                if (!isWideDesktop) ...[
                                  const StockPilotMark(
                                      size: 28, showText: true),
                                  const SizedBox(width: 12),
                                ],
                                Text(
                                  _selectedIndex == 0
                                      ? 'Overview'
                                      : _titles[_selectedIndex],
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textCharcoal,
                                  ),
                                ),
                                const Spacer(),
                                InkWell(
                                  borderRadius: BorderRadius.circular(12),
                                  onTap: _openBusinessProfile,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 7,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.surfaceWhite,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: AppColors.borderSubtle,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(Icons.storefront_outlined,
                                            size: 16,
                                            color: AppColors.primarySage),
                                        const SizedBox(width: 8),
                                        ConstrainedBox(
                                          constraints: const BoxConstraints(
                                              maxWidth: 180),
                                          child: Text(
                                            _shopName,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                              color: AppColors.textCharcoal,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                IconButton(
                                  tooltip: 'Alerts',
                                  onPressed: _openAlerts,
                                  icon: Badge(
                                    isLabelVisible: alertCount(_products) > 0,
                                    label: Text('${alertCount(_products)}'),
                                    backgroundColor: AppColors.errorRed,
                                    textColor: AppColors.onAccent,
                                    child:
                                        const Icon(Icons.notifications_outlined),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Expanded(child: animatedBody),
                        ],
                      ),
                    ),
                  ),
                ],
              )
            : SafeArea(child: animatedBody),
      ),
      floatingActionButton: _selectedIndex == 1
          ? FloatingActionButton.extended(
              onPressed: () => _openProductFormDialog(),
              icon: const Icon(Icons.add),
              label: const Text('Add Product'),
            )
          : null,
      bottomNavigationBar: isDesktop
          ? null
          : SafeArea(
              top: false,
              child: Container(
                margin: const EdgeInsets.fromLTRB(14, 0, 14, 10),
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: AppColors.surfaceWhite,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: AppColors.borderSubtle, width: 1),
                  boxShadow: SaasStyle.cardShadow,
                ),
                child: NavigationBar(
                  selectedIndex: _selectedIndex,
                  onDestinationSelected: _selectTab,
                  destinations: const [
                    NavigationDestination(
                      icon: Icon(Icons.dashboard_outlined),
                      selectedIcon: Icon(Icons.dashboard_rounded),
                      label: 'Dashboard',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.inventory_2_outlined),
                      selectedIcon: Icon(Icons.inventory_2_rounded),
                      label: 'Inventory',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.point_of_sale_outlined),
                      selectedIcon: Icon(Icons.point_of_sale_rounded),
                      label: 'Sales',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.bar_chart_outlined),
                      selectedIcon: Icon(Icons.bar_chart_rounded),
                      label: 'Reports',
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

// ============================================================================
// ALERTS: out of stock, low stock, expiring soon + Restock sheet
// ============================================================================

/// Number of products that need attention.
int alertCount(List<Product> products) =>
    products.where((p) => p.needsAttention).length;

/// Lower number = more urgent.
int alertRank(Product p) {
  if (p.isOutOfStock) return 0;
  if (p.isExpired) return 1;
  if (p.isLowStock) return 2;
  return 3;
}

String alertReasonText(Product p) {
  if (p.isOutOfStock) return 'Out of stock';
  if (p.isExpired) return 'Expired ${fmtDate(p.expiryDate!)}';
  if (p.hasSizeVariants) {
    final out = p.outOfStockSizes;
    final low = p.lowStockSizes;
    final parts = <String>[];
    if (out.isNotEmpty) {
      parts.add('Out: ${out.join(', ')}');
    }
    if (low.isNotEmpty) {
      parts.add(
        'Low: ${low.map((s) => '$s (${p.sizeStock![s]})').join(', ')}',
      );
    }
    if (parts.isNotEmpty) return parts.join(' · ');
  }
  if (p.isLowStock) {
    return 'Low: ${p.quantity} left (limit ${p.minStockLevel})';
  }
  final d = p.daysToExpiry ?? 0;
  return d == 0
      ? 'Expires today'
      : 'Expires in $d ${d == 1 ? 'day' : 'days'}';
}

Color alertReasonColor(Product p) =>
    (p.isOutOfStock || p.isExpired) ? AppColors.errorRed : AppColors.warningAmber;

/// Opens the Restock bottom sheet for a product.
Future<void> showRestockSheet(
  BuildContext context,
  Product product,
  void Function(int added, DateTime? newExpiry, {String? size}) onSave,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surfaceCreamLight,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => _RestockSheet(product: product, onSave: onSave),
  );
}

class _RestockSheet extends StatefulWidget {
  final Product product;
  final void Function(int added, DateTime? newExpiry, {String? size}) onSave;

  const _RestockSheet({required this.product, required this.onSave});

  @override
  State<_RestockSheet> createState() => _RestockSheetState();
}

class _RestockSheetState extends State<_RestockSheet> {
  final _formKey = GlobalKey<FormState>();
  final _qtyController = TextEditingController();
  DateTime? _newExpiry;
  String? _selectedSize;

  @override
  void initState() {
    super.initState();
    final p = widget.product;
    if (p.hasSizeVariants) {
      // Pre-select the first out-of-stock or low-stock size when restocking.
      if (p.outOfStockSizes.isNotEmpty) {
        _selectedSize = p.outOfStockSizes.first;
      } else if (p.lowStockSizes.isNotEmpty) {
        _selectedSize = p.lowStockSizes.first;
      } else {
        _selectedSize = p.sizeStock!.keys.first;
      }
    }
  }

  @override
  void dispose() {
    _qtyController.dispose();
    super.dispose();
  }

  Future<void> _pickExpiry() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate:
          _newExpiry ?? widget.product.expiryDate ?? now.add(const Duration(days: 365)),
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 10),
      helpText: 'New expiry date',
    );
    if (picked != null) setState(() => _newExpiry = picked);
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final added = int.parse(_qtyController.text.trim());
    Navigator.pop(context);
    widget.onSave(added, _newExpiry, size: _selectedSize);
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.product;
    final isSupplement =
        kSupplementCategories.contains(p.category) || p.expiryDate != null;
    final currentSelectedQty =
        p.hasSizeVariants ? p.stockForSize(_selectedSize) : p.quantity;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        MediaQuery.viewInsetsOf(context).bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Restock ${p.name}',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textCharcoal,
                ),
              ),
              if (p.detailsLine.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  p.detailsLine,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
              const SizedBox(height: 6),
              if (p.hasSizeVariants) ...[
                const Text(
                  'Select size to restock',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: p.sizeStock!.entries.map((e) {
                    final selected = _selectedSize == e.key;
                    return ChoiceChip(
                      label: Text('${e.key} (${e.value})'),
                      selected: selected,
                      selectedColor: AppColors.primarySage,
                      backgroundColor: AppColors.surfaceWhite,
                      side: BorderSide(
                        color: selected
                            ? AppColors.primarySage
                            : (e.value == 0
                                ? AppColors.errorRed
                                : (e.value <= p.minStockLevel
                                    ? AppColors.warningAmber
                                    : AppColors.borderSubtle)),
                      ),
                      labelStyle: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: selected
                            ? AppColors.onAccent
                            : AppColors.textCharcoal,
                      ),
                      onSelected: (_) =>
                          setState(() => _selectedSize = e.key),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 8),
                Text(
                  'Current stock for Size ${_selectedSize ?? '-'}: $currentSelectedQty (total: ${p.quantity})',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primarySageDark,
                  ),
                ),
              ] else
                Text(
                  'Current stock: ${p.quantity}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primarySageDark,
                  ),
                ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _qtyController,
                autofocus: true,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Quantity to add *',
                  hintText: 'e.g. 20',
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) {
                    return 'Enter how many units arrived';
                  }
                  final n = int.tryParse(v.trim());
                  if (n == null) return 'Please enter a whole number';
                  if (n <= 0) return 'Enter at least 1';
                  return null;
                },
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [5, 10, 20, 50].map((n) {
                  return ActionChip(
                    label: Text('+$n'),
                    backgroundColor: AppColors.lightGreenAccent,
                    side: const BorderSide(color: AppColors.primarySageTint),
                    labelStyle: const TextStyle(
                      color: AppColors.primarySageDark,
                      fontWeight: FontWeight.w600,
                    ),
                    onPressed: () {
                      setState(() => _qtyController.text = '$n');
                    },
                  );
                }).toList(),
              ),
              AnimatedBuilder(
                animation: _qtyController,
                builder: (context, _) {
                  final n = int.tryParse(_qtyController.text.trim());
                  if (n == null || n <= 0) return const SizedBox(height: 8);
                  return Padding(
                    padding: const EdgeInsets.only(top: 8, bottom: 4),
                    child: Text(
                      p.hasSizeVariants
                          ? 'Size ${_selectedSize ?? '-'} will be ${currentSelectedQty + n} (total: ${p.quantity + n})'
                          : 'New stock will be ${p.quantity + n}',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.successGreen,
                      ),
                    ),
                  );
                },
              ),
              if (isSupplement) ...[
                const SizedBox(height: 8),
                InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: _pickExpiry,
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'New expiry date (optional)',
                      suffixIcon:
                          Icon(Icons.calendar_today_outlined, size: 20),
                    ),
                    child: Text(
                      _newExpiry == null
                          ? (p.expiryDate == null
                              ? 'Tap to choose'
                              : 'Keep ${fmtDate(p.expiryDate!)}')
                          : fmtDate(_newExpiry!),
                      style: TextStyle(
                        color: _newExpiry == null
                            ? AppColors.textSubtle
                            : AppColors.textCharcoal,
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _save,
                  icon: const Icon(Icons.add_box_outlined, size: 20),
                  label: const Text('Save restock'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bottom sheet to view or update the active business profile & categories.
class _BusinessProfileSheet extends StatefulWidget {
  final String initialShopName;
  final String initialOwnerName;
  final String initialBusinessType;
  final List<String> initialCategories;
  final String email;
  final void Function(String shopName) onSaved;
  final VoidCallback onLogout;

  const _BusinessProfileSheet({
    required this.initialShopName,
    required this.initialOwnerName,
    required this.initialBusinessType,
    required this.initialCategories,
    required this.email,
    required this.onSaved,
    required this.onLogout,
  });

  @override
  State<_BusinessProfileSheet> createState() => _BusinessProfileSheetState();
}

class _BusinessProfileSheetState extends State<_BusinessProfileSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _shopCtrl;
  late final TextEditingController _ownerCtrl;
  final TextEditingController _newCatCtrl = TextEditingController();
  late String _businessType;
  late List<String> _categories;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _shopCtrl = TextEditingController(text: widget.initialShopName);
    _ownerCtrl = TextEditingController(text: widget.initialOwnerName);
    _businessType = kBusinessCategoryPresets.containsKey(widget.initialBusinessType)
        ? widget.initialBusinessType
        : kBusinessCategoryPresets.keys.first;
    _categories = List<String>.from(widget.initialCategories);
  }

  @override
  void dispose() {
    _shopCtrl.dispose();
    _ownerCtrl.dispose();
    _newCatCtrl.dispose();
    super.dispose();
  }

  void _addCategory() {
    final text = _newCatCtrl.text.trim();
    if (text.isEmpty) return;
    if (_categories.any((c) => c.toLowerCase() == text.toLowerCase())) {
      _newCatCtrl.clear();
      return;
    }
    setState(() {
      _categories.add(text);
      _newCatCtrl.clear();
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_categories.isEmpty) {
      setState(() => _error = 'Keep at least one product category.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await AuthService.saveBusinessProfile(
        shopName: _shopCtrl.text,
        ownerName: _ownerCtrl.text,
        businessType: _businessType,
        categories: _categories,
      );
      if (!mounted) return;
      Navigator.pop(context);
      widget.onSaved(_shopCtrl.text.trim());
    } catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = AuthService.friendlyError(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        14,
        20,
        MediaQuery.viewInsetsOf(context).bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: AppColors.borderSubtle,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.lightGreenAccent,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.primarySageTint),
                    ),
                    child: const Icon(
                      Icons.storefront_outlined,
                      color: AppColors.primarySage,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Business Profile & Settings',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textCharcoal,
                          ),
                        ),
                        if (widget.email.isNotEmpty)
                          Text(
                            widget.email,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textMuted,
                            ),
                          ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded,
                        color: AppColors.textMuted),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              SaasCard(
                color: AppColors.backgroundCream,
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'BUSINESS DETAILS',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.9,
                        color: AppColors.textSubtle,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _shopCtrl,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Shop / business name *',
                        hintText: 'e.g. Apex Nutrition',
                        prefixIcon: Icon(Icons.store_outlined, size: 20),
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Business name cannot be empty'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _ownerCtrl,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Owner name *',
                        hintText: 'e.g. Ali Khan',
                        prefixIcon: Icon(Icons.person_outline, size: 20),
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Owner name cannot be empty'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: _businessType,
                      dropdownColor: AppColors.surfaceCreamLight,
                      decoration: const InputDecoration(
                        labelText: 'Business type',
                        prefixIcon: Icon(Icons.category_outlined, size: 20),
                      ),
                      items: kBusinessCategoryPresets.keys
                          .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                          .toList(),
                      onChanged: (v) {
                        if (v == null) return;
                        setState(() => _businessType = v);
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              SaasCard(
                color: AppColors.backgroundCream,
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'PRODUCT CATEGORIES',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.9,
                            color: AppColors.textSubtle,
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () {
                            final preset =
                                kBusinessCategoryPresets[_businessType];
                            if (preset == null) return;
                            setState(
                                () => _categories = List<String>.from(preset));
                          },
                          icon: const Icon(Icons.auto_fix_high, size: 15),
                          label: const Text('Apply preset'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final c in _categories)
                          InputChip(
                            label: Text(c),
                            labelStyle: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textCharcoal,
                            ),
                            backgroundColor: AppColors.surfaceWhite,
                            side:
                                const BorderSide(color: AppColors.borderSubtle),
                            deleteIconColor: AppColors.textMuted,
                            onDeleted: _categories.length > 1
                                ? () => setState(() => _categories.remove(c))
                                : null,
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _newCatCtrl,
                            textCapitalization: TextCapitalization.words,
                            decoration: const InputDecoration(
                              labelText: 'Add custom category',
                              hintText: 'e.g. Beverages',
                            ),
                            onSubmitted: (_) => _addCategory(),
                          ),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton(
                          onPressed: _addCategory,
                          child: const Text('Add'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.errorRedLight,
                    borderRadius: BorderRadius.circular(12),
                    border:
                        Border.all(color: AppColors.errorRed.withAlpha(90)),
                  ),
                  child: Text(
                    _error!,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textCharcoal,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 18),
              Row(
                children: [
                  TextButton.icon(
                    onPressed: _saving
                        ? null
                        : () {
                            Navigator.pop(context);
                            widget.onLogout();
                          },
                    icon: const Icon(Icons.logout_rounded,
                        size: 18, color: AppColors.errorRed),
                    label: const Text('Log out',
                        style: TextStyle(color: AppColors.errorRed)),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _saving ? null : _save,
                      icon: _saving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.onAccent,
                              ),
                            )
                          : const Icon(Icons.check_rounded, size: 18),
                      label: const Text('Save changes'),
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
}

/// Alerts screen: Out of stock, Low stock, Expiring soon.
class AlertsScreen extends StatefulWidget {
  final List<Product> products;
  final void Function(
    Product product,
    int added,
    DateTime? newExpiry, {
    String? size,
  }) onRestock;

  const AlertsScreen({
    super.key,
    required this.products,
    required this.onRestock,
  });

  @override
  State<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends State<AlertsScreen> {
  void _restock(Product p) {
    showRestockSheet(context, p, (added, expiry, {size}) {
      widget.onRestock(p, added, expiry, size: size);
      if (mounted) setState(() {});
    });
  }

  Widget _section({
    required String title,
    required IconData icon,
    required Color color,
    required List<Product> items,
  }) {
    if (items.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SaasSectionHeader(
            title: title,
            trailing: SaasStatusBadge(
              label: '${items.length} ${items.length == 1 ? 'item' : 'items'}',
              backgroundColor: color.withAlpha(32),
              foregroundColor: color,
              icon: icon,
            ),
          ),
          const SizedBox(height: 10),
          for (final p in items)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: SaasCard(
                padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: color.withAlpha(30),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(icon, size: 20, color: color),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            p.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textCharcoal,
                            ),
                          ),
                          if (p.detailsLine.isNotEmpty)
                            Text(
                              p.detailsLine,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textMuted,
                              ),
                            ),
                          const SizedBox(height: 4),
                          Text(
                            alertReasonText(p),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: alertReasonColor(p),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    OutlinedButton(
                      onPressed: () => _restock(p),
                      child: const Text('Restock'),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final all = widget.products;
    final out = all.where((p) => p.isOutOfStock).toList()
      ..sort((a, b) => a.name.compareTo(b.name));
    final low = all.where((p) => p.isLowStock).toList()
      ..sort((a, b) => a.quantity.compareTo(b.quantity));
    final expiring = all.where((p) => p.isExpired || p.isExpiringSoon).toList()
      ..sort((a, b) => (a.daysToExpiry ?? 0).compareTo(b.daysToExpiry ?? 0));
    final total = alertCount(all);

    return Scaffold(
      appBar: AppBar(title: const Text('Stock Alerts')),
      body: FloatingBackground(
        child: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 840),
              child: total == 0
                  ? const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(
                        child: SaasEmptyState(
                          icon: Icons.check_circle_outline_rounded,
                          title: 'All clear',
                          message:
                              'No out-of-stock, low-stock, or expiring products right now.',
                        ),
                      ),
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
                      children: [
                        _section(
                          title: 'Out of stock',
                          icon: Icons.remove_shopping_cart_outlined,
                          color: AppColors.errorRed,
                          items: out,
                        ),
                        _section(
                          title: 'Low stock',
                          icon: Icons.warning_amber_rounded,
                          color: AppColors.warningAmber,
                          items: low,
                        ),
                        _section(
                          title: 'Expiring soon',
                          icon: Icons.schedule,
                          color: AppColors.secondaryPink,
                          items: expiring,
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// SALES ANALYTICS HELPERS (used by Dashboard and Reports)
// ============================================================================

bool sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

double revenueOnDay(List<Sale> sales, DateTime day) => sales
    .where((s) => sameDay(s.date, day))
    .fold<double>(0, (sum, s) => sum + s.total);

/// Revenue for each of the last [days] days, oldest first (today is last).
List<double> dailyRevenue(List<Sale> sales, int days) {
  final now = DateTime.now();
  return List.generate(days, (i) {
    final day = DateTime(now.year, now.month, now.day - (days - 1 - i));
    return revenueOnDay(sales, day);
  });
}

/// A product with its total units sold and sales amount.
class TopProduct {
  final String name;
  final String details;
  int units;
  double revenue;
  TopProduct(this.name, this.details, this.units, this.revenue);
}

List<TopProduct> topProducts(Iterable<Sale> sales, {int limit = 5}) {
  final map = <String, TopProduct>{};
  for (final sale in sales) {
    for (final i in sale.items) {
      final t = map.putIfAbsent(
        i.productId,
        () => TopProduct(i.name, i.details, 0, 0),
      );
      t.units += i.quantity;
      t.revenue += i.lineTotal;
    }
  }
  final list = map.values.toList()
    ..sort((a, b) => b.units != a.units
        ? b.units.compareTo(a.units)
        : b.revenue.compareTo(a.revenue));
  return list.take(limit).toList();
}

// ============================================================================
// 1. DASHBOARD VIEW
// ============================================================================

/// The Dashboard view: business overview, today's revenue, live inventory KPIs,
/// stock health, alerts, best sellers, recent transactions, and quick actions.
class DashboardView extends StatelessWidget {
  final List<Product> products;
  final String shopName;
  final String ownerName;
  final String businessType;
  final bool hasProfile;
  final VoidCallback? onEditBusiness;
  final VoidCallback onAddProductPressed;
  final VoidCallback? onScanProduct;
  final VoidCallback onOpenAlerts;
  final VoidCallback onOpenInventory;
  final void Function(Product) onRestock;
  final List<Sale> sales;
  final VoidCallback onNewSale;

  const DashboardView({
    super.key,
    required this.sales,
    required this.onNewSale,
    required this.products,
    this.shopName = 'My Business',
    this.ownerName = '',
    this.businessType = '',
    this.hasProfile = true,
    this.onEditBusiness,
    required this.onAddProductPressed,
    this.onScanProduct,
    required this.onOpenAlerts,
    required this.onOpenInventory,
    required this.onRestock,
  });

  Widget _responsiveGrid({
    required bool wide,
    required List<Widget> items,
  }) {
    if (wide) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const SizedBox(width: 12),
            Expanded(child: items[i]),
          ],
        ],
      );
    }
    return Column(
      children: [
        for (var i = 0; i < items.length; i += 2) ...[
          if (i > 0) const SizedBox(height: 12),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: items[i]),
                const SizedBox(width: 12),
                Expanded(
                  child: i + 1 < items.length
                      ? items[i + 1]
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final totalItems = products.length;
    final lowStockCount = products.where((p) => p.isLowStock).length;
    final outOfStockCount = products.where((p) => p.isOutOfStock).length;
    final inStockCount =
        products.where((p) => !p.isLowStock && !p.isOutOfStock).length;
    final expiringCount =
        products.where((p) => p.isExpiringSoon || p.isExpired).length;
    final totalInventoryValue =
        products.fold<double>(0.0, (sum, p) => sum + (p.price * p.quantity));
    final attention = products.where((p) => p.needsAttention).toList()
      ..sort((a, b) => alertRank(a).compareTo(alertRank(b)));

    // Sales numbers for the hero card, chart, top sellers, and recent transactions
    final now = DateTime.now();
    final todayRevenue = revenueOnDay(sales, now);
    final yesterdayRevenue =
        revenueOnDay(sales, DateTime(now.year, now.month, now.day - 1));
    final todayCount = sales.where((s) => sameDay(s.date, now)).length;
    final last7 = dailyRevenue(sales, 7);
    final peak7 = last7.fold<double>(0, (m, v) => v > m ? v : m);
    final weekStart = DateTime(now.year, now.month, now.day - 6);
    final weekTop = topProducts(
      sales.where((s) => !s.date.isBefore(weekStart)),
      limit: 3,
    );
    const weekdayLetters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    String changeText;
    if (yesterdayRevenue > 0) {
      final pct =
          ((todayRevenue - yesterdayRevenue) / yesterdayRevenue * 100).round();
      changeText = '${pct >= 0 ? '+' : ''}$pct% vs yesterday';
    } else {
      changeText = todayRevenue > 0 ? 'No sales yesterday' : 'No sales yet';
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 880;
        final fourCols = constraints.maxWidth >= 760;

        final businessCard = SaasCard(
          onTap: onEditBusiness,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.lightGreenAccent,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.primarySageTint),
                ),
                child: const Icon(
                  Icons.storefront_outlined,
                  color: AppColors.primarySage,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      hasProfile ? shopName : 'Complete your business profile',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textCharcoal,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      hasProfile
                          ? ([
                              if (ownerName.isNotEmpty) ownerName,
                              if (businessType.isNotEmpty) businessType,
                            ].join(' · ').isNotEmpty
                              ? [
                                  if (ownerName.isNotEmpty) ownerName,
                                  if (businessType.isNotEmpty) businessType,
                                ].join(' · ')
                              : 'Active workspace')
                          : 'Tap to add your shop name, owner & categories',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              SaasStatusBadge(
                label: hasProfile ? 'Manage' : 'Set up',
                backgroundColor: AppColors.surfaceCreamLight,
                foregroundColor: AppColors.primarySageDark,
                icon: Icons.tune_rounded,
              ),
            ],
          ),
        );

        final quickActions = Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            ElevatedButton.icon(
              onPressed: onNewSale,
              icon: const Icon(Icons.point_of_sale_rounded, size: 18),
              label: const Text('New Sale'),
            ),
            OutlinedButton.icon(
              onPressed: onScanProduct ?? onAddProductPressed,
              icon: const Icon(Icons.qr_code_scanner_rounded, size: 18),
              label: const Text('Scan Product'),
            ),
            OutlinedButton.icon(
              onPressed: onAddProductPressed,
              icon: const Icon(Icons.add_box_outlined, size: 18),
              label: const Text('Add Product'),
            ),
          ],
        );

        final revenueHero = FadeSlideIn(
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.surfaceWhite,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.primarySageTint, width: 1.2),
              gradient: LinearGradient(
                colors: [
                  AppColors.primarySage.withAlpha(65),
                  AppColors.secondaryPink.withAlpha(48),
                  AppColors.surfaceWhite,
                ],
                stops: const [0.0, 0.55, 1.0],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              boxShadow: SaasStyle.cardShadow,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        "Today's revenue",
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primarySageDark,
                        ),
                      ),
                    ),
                    SaasStatusBadge(
                      label: changeText,
                      backgroundColor:
                          AppColors.backgroundCream.withAlpha(185),
                      foregroundColor: AppColors.textCharcoal,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  rs(todayRevenue),
                  style: const TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    letterSpacing: -0.6,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$todayCount ${todayCount == 1 ? 'sale' : 'sales'} today · ${sales.length} total recorded',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 54,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (var i = 0; i < last7.length; i++)
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                Container(
                                  height: peak7 > 0
                                      ? 5 + 31 * (last7[i] / peak7)
                                      : 5,
                                  decoration: BoxDecoration(
                                    gradient: i == last7.length - 1
                                        ? const LinearGradient(
                                            colors: [
                                              AppColors.secondaryPink,
                                              AppColors.primarySage,
                                            ],
                                            begin: Alignment.topCenter,
                                            end: Alignment.bottomCenter,
                                          )
                                        : null,
                                    color: i == last7.length - 1
                                        ? null
                                        : AppColors.primarySage.withAlpha(95),
                                    borderRadius: BorderRadius.circular(5),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  weekdayLetters[DateTime(
                                        now.year,
                                        now.month,
                                        now.day - (last7.length - 1 - i),
                                      ).weekday -
                                      1],
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: i == last7.length - 1
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: i == last7.length - 1
                                        ? AppColors.textCharcoal
                                        : AppColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );

        final kpiCards = [
          SaasKpiCard(
            title: 'Total Products',
            value: '$totalItems',
            subtitle: 'Active catalog',
            icon: Icons.inventory_2_outlined,
            accentColor: AppColors.primarySage,
            badgeBg: AppColors.lightGreenAccent,
            badgeTextColor: AppColors.primarySageDark,
            onTap: onOpenInventory,
          ),
          SaasKpiCard(
            title: 'Inventory Value',
            value: rs(totalInventoryValue),
            subtitle: 'Selling value',
            icon: Icons.account_balance_wallet_outlined,
            accentColor: AppColors.successGreen,
            badgeBg: AppColors.successGreenLight,
            badgeTextColor: AppColors.successGreen,
            onTap: onOpenInventory,
          ),
          SaasKpiCard(
            title: 'Low-Stock Alerts',
            value: '${lowStockCount + outOfStockCount}',
            subtitle: outOfStockCount > 0
                ? '$outOfStockCount out · $lowStockCount low'
                : (lowStockCount > 0 ? 'Restock needed' : 'Stock healthy'),
            icon: Icons.warning_amber_rounded,
            accentColor: (lowStockCount + outOfStockCount) > 0
                ? AppColors.warningAmber
                : AppColors.successGreen,
            badgeBg: (lowStockCount + outOfStockCount) > 0
                ? AppColors.warningAmberLight
                : AppColors.successGreenLight,
            badgeTextColor: (lowStockCount + outOfStockCount) > 0
                ? AppColors.warningAmber
                : AppColors.successGreen,
            onTap: onOpenAlerts,
          ),
          SaasKpiCard(
            title: 'Total Sales',
            value: '${sales.length}',
            subtitle: expiringCount > 0
                ? '$expiringCount expiring soon'
                : '$todayCount today',
            icon: Icons.receipt_long_outlined,
            accentColor: AppColors.secondaryPink,
            badgeBg: AppColors.pinkLight,
            badgeTextColor: AppColors.secondaryPink,
            onTap: expiringCount > 0 ? onOpenAlerts : onNewSale,
          ),
        ];

        final stockHealthCard = SaasCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SaasSectionHeader(
                title: 'Stock Health Breakdown',
                subtitle: '$totalItems total SKUs tracked',
                trailing: SaasStatusBadge(
                  label: '$inStockCount healthy',
                  backgroundColor: AppColors.successGreenLight,
                  foregroundColor: AppColors.successGreen,
                  showDot: true,
                ),
              ),
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Row(
                  children: [
                    Expanded(
                      flex: inStockCount > 0 ? inStockCount : 1,
                      child: Container(
                        height: 10,
                        color: AppColors.successGreen,
                      ),
                    ),
                    if (lowStockCount > 0)
                      Expanded(
                        flex: lowStockCount,
                        child: Container(
                          height: 10,
                          color: AppColors.warningAmber,
                        ),
                      ),
                    if (outOfStockCount > 0)
                      Expanded(
                        flex: outOfStockCount,
                        child: Container(
                          height: 10,
                          color: AppColors.errorRed,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 16,
                runSpacing: 8,
                children: [
                  HealthLegend(
                    label: 'In Stock ($inStockCount)',
                    color: AppColors.successGreen,
                  ),
                  HealthLegend(
                    label: 'Low Stock ($lowStockCount)',
                    color: AppColors.warningAmber,
                  ),
                  HealthLegend(
                    label: 'Out of Stock ($outOfStockCount)',
                    color: AppColors.errorRed,
                  ),
                ],
              ),
            ],
          ),
        );

        final needsAttentionWidget = attention.isEmpty
            ? const SizedBox.shrink()
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SaasSectionHeader(
                    title: 'Needs attention',
                    subtitle: 'Low, depleted, or expiring items',
                    trailing: TextButton(
                      onPressed: onOpenAlerts,
                      child: Text('View all (${alertCount(products)})'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  for (final p in attention.take(5))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: SaasCard(
                        padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    p.name,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textCharcoal,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    alertReasonText(p),
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: alertReasonColor(p),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            OutlinedButton(
                              onPressed: () => onRestock(p),
                              child: const Text('Restock'),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              );

        final topSellersWidget = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SaasSectionHeader(
              title: 'Top sellers this week',
              subtitle: 'Best-performing products in the last 7 days',
            ),
            const SizedBox(height: 10),
            if (weekTop.isEmpty)
              const SaasEmptyState(
                icon: Icons.trending_up_rounded,
                title: 'No sales yet this week',
                message:
                    'Make a sale from the Sales & POS tab to track best sellers.',
              )
            else
              for (var i = 0; i < weekTop.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: SaasCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 28,
                          height: 28,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: AppColors.lightGreenAccent,
                            borderRadius: BorderRadius.circular(9),
                            border:
                                Border.all(color: AppColors.primarySageTint),
                          ),
                          child: Text(
                            '${i + 1}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primarySage,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                weekTop[i].name,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textCharcoal,
                                ),
                              ),
                              if (weekTop[i].details.isNotEmpty)
                                Text(
                                  weekTop[i].details,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        SaasStatusBadge(
                          label: '${weekTop[i].units} sold',
                          backgroundColor: AppColors.lightGreenAccent,
                          foregroundColor: AppColors.primarySageDark,
                        ),
                      ],
                    ),
                  ),
                ),
          ],
        );

        final recentTxWidget = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SaasSectionHeader(
              title: 'Recent transactions',
              subtitle: 'Latest confirmed orders',
              trailing: TextButton(
                onPressed: onNewSale,
                child: const Text('Open POS'),
              ),
            ),
            const SizedBox(height: 8),
            if (sales.isEmpty)
              const SaasEmptyState(
                icon: Icons.receipt_long_outlined,
                title: 'No recent transactions',
                message: 'Confirmed sales and receipts will appear here.',
              )
            else
              for (final sale in sales.take(4))
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: SaasCard(
                    onTap: onNewSale,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: AppColors.successGreenLight,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.receipt_long_rounded,
                            color: AppColors.successGreen,
                            size: 18,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Sale #${sale.number}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textCharcoal,
                                ),
                              ),
                              Text(
                                '${sale.itemCount} ${sale.itemCount == 1 ? 'item' : 'items'} · ${fmtDateTime(sale.date)}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '+${rs(sale.total)}',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.successGreen,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
          ],
        );

        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            wide ? 24 : 16,
            18,
            wide ? 24 : 16,
            28,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (wide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: SaasPageHeader(
                        title: 'Business Overview',
                        subtitle: hasProfile
                            ? 'Live inventory, revenue, and alerts for $shopName'
                            : 'Manage your inventory, sales, and performance',
                      ),
                    ),
                    const SizedBox(width: 16),
                    quickActions,
                  ],
                )
              else ...[
                businessCard,
                const SizedBox(height: 14),
                quickActions,
              ],
              const SizedBox(height: 16),

              if (wide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 6, child: revenueHero),
                    const SizedBox(width: 16),
                    Expanded(
                      flex: 4,
                      child: Column(
                        children: [
                          businessCard,
                          const SizedBox(height: 14),
                          stockHealthCard,
                        ],
                      ),
                    ),
                  ],
                )
              else
                revenueHero,

              const SizedBox(height: 20),
              const SaasSectionHeader(
                title: 'Key Metrics',
                subtitle: 'Real-time store performance',
              ),
              const SizedBox(height: 12),
              _responsiveGrid(wide: fourCols, items: kpiCards),

              if (!wide) ...[
                const SizedBox(height: 18),
                stockHealthCard,
              ],

              const SizedBox(height: 22),
              if (wide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (attention.isNotEmpty) ...[
                      Expanded(child: needsAttentionWidget),
                      const SizedBox(width: 18),
                    ],
                    Expanded(child: topSellersWidget),
                    const SizedBox(width: 18),
                    Expanded(child: recentTxWidget),
                  ],
                )
              else ...[
                if (attention.isNotEmpty) ...[
                  needsAttentionWidget,
                  const SizedBox(height: 14),
                ],
                topSellersWidget,
                const SizedBox(height: 14),
                recentTxWidget,
              ],
            ],
          ),
        );
      },
    );
  }
}

/// A reusable card widget to display a single metric (e.g., Total Items, Sales).
class MetricCard extends StatelessWidget {
  final String title;
  final String value;
  final String badgeText;
  final IconData icon;
  final Color accentColor;
  final Color badgeBg;
  final Color badgeTextColor;
  final VoidCallback? onTap;

  const MetricCard({
    super.key,
    required this.title,
    required this.value,
    required this.badgeText,
    required this.icon,
    required this.accentColor,
    required this.badgeBg,
    required this.badgeTextColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textMuted,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: badgeBg,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, color: accentColor, size: 18),
                  ),
                ],
              ),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textCharcoal,
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  badgeText,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: badgeTextColor,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Helper widget for the health legend dots.
class HealthLegend extends StatelessWidget {
  final String label;
  final Color color;

  const HealthLegend({super.key, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: AppColors.textMuted,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

// ============================================================================
// 2. INVENTORY VIEW (TAB 1)
// ============================================================================

/// Inventory screen: summary, search, category and status filters, sort,
/// edit and delete (with undo).
class InventoryView extends StatefulWidget {
  final List<Product> products;
  final List<String> categories;
  final VoidCallback onAddProduct;
  final VoidCallback? onScanProduct;
  final Function(Product) onEditProduct;
  final Function(String) onDeleteProduct;

  const InventoryView({
    super.key,
    required this.products,
    this.categories = kDefaultCategories,
    required this.onAddProduct,
    this.onScanProduct,
    required this.onEditProduct,
    required this.onDeleteProduct,
  });

  @override
  State<InventoryView> createState() => _InventoryViewState();
}

class _InventoryViewState extends State<InventoryView> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedCategory = 'All';
  String _selectedStatus = 'All';
  String _sortBy = 'Name A-Z';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _confirmDelete(Product product) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        backgroundColor: AppColors.surfaceWhite,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: SaasStyle.border),
        ),
        title: const Row(
          children: [
            Icon(Icons.delete_outline_rounded,
                color: AppColors.errorRed, size: 22),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Delete Product',
                style: TextStyle(
                  color: AppColors.textCharcoal,
                  fontWeight: FontWeight.w700,
                  fontSize: 18,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          'Are you sure you want to delete "${product.name}"? This action will remove it from the inventory list.',
          style: const TextStyle(
            color: AppColors.textMuted,
            fontSize: 13.5,
            height: 1.45,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'Cancel',
              style: TextStyle(color: AppColors.textMuted),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.errorRed,
              foregroundColor: AppColors.onAccent,
            ),
            onPressed: () {
              Navigator.pop(ctx);
              widget.onDeleteProduct(product.id);
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // 1. Inventory Summary Calculations
    final totalProducts = widget.products.length;
    final totalStockUnits =
        widget.products.fold<int>(0, (sum, p) => sum + p.quantity);
    final lowStockCount = widget.products.where((p) => p.isLowStock).length;
    final totalInventoryValue = widget.products
        .fold<double>(0.0, (sum, p) => sum + (p.price * p.quantity));

    // 2. Filter products by search query, category, and stock status
    final filtered = widget.products.where((p) {
      if (_searchQuery.isNotEmpty) {
        final query = _searchQuery.toLowerCase();
        final matchesName = p.name.toLowerCase().contains(query);
        final matchesCategory = p.category.toLowerCase().contains(query);
        final matchesBrand = p.brand.toLowerCase().contains(query);
        final matchesFlavor = (p.flavor ?? '').toLowerCase().contains(query);
        final matchesBarcode = (p.barcode ?? '').toLowerCase().contains(query);
        final matchesDescription =
            (p.description ?? '').toLowerCase().contains(query);
        if (!matchesName &&
            !matchesCategory &&
            !matchesBrand &&
            !matchesFlavor &&
            !matchesBarcode &&
            !matchesDescription) {
          return false;
        }
      }

      if (_selectedCategory != 'All' &&
          p.category.toLowerCase() != _selectedCategory.toLowerCase()) {
        return false;
      }

      if (_selectedStatus == 'Low Stock') return p.isLowStock;
      if (_selectedStatus == 'Out of Stock') return p.isOutOfStock;
      if (_selectedStatus == 'In Stock') return p.isInStock;

      return true;
    }).toList();

    // Sort the filtered list.
    int attentionRank(Product p) => p.isLowStock ? 0 : (p.isOutOfStock ? 1 : 2);
    filtered.sort((a, b) {
      switch (_sortBy) {
        case 'Low stock first':
          final c = attentionRank(a).compareTo(attentionRank(b));
          return c != 0 ? c : a.quantity.compareTo(b.quantity);
        case 'Expiring first':
          final da = a.daysToExpiry;
          final db = b.daysToExpiry;
          if (da == null && db == null) return a.name.compareTo(b.name);
          if (da == null) return 1;
          if (db == null) return -1;
          return da.compareTo(db);
        case 'Price (high to low)':
          return b.price.compareTo(a.price);
        default:
          return a.name.toLowerCase().compareTo(b.name.toLowerCase());
      }
    });

    final width = MediaQuery.sizeOf(context).width;
    final isWideHeader = width >= 660;
    final isDesktopTable = width >= 960;
    final kpiColumns = width >= 780 ? 4 : 2;
    final inStockCount = widget.products.where((p) => p.isInStock).length;
    final outStockCount = widget.products.where((p) => p.isOutOfStock).length;

    final actionButtons = Row(
      mainAxisSize: isWideHeader ? MainAxisSize.min : MainAxisSize.max,
      children: [
        if (isWideHeader) ...[
          OutlinedButton.icon(
            onPressed: widget.onAddProduct,
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('Add Manually'),
          ),
          const SizedBox(width: 10),
          ElevatedButton.icon(
            onPressed: widget.onScanProduct ?? widget.onAddProduct,
            icon: const Icon(Icons.qr_code_scanner_rounded, size: 18),
            label: const Text('Scan Product'),
          ),
        ] else ...[
          Expanded(
            child: ElevatedButton.icon(
              onPressed: widget.onScanProduct ?? widget.onAddProduct,
              icon: const Icon(Icons.qr_code_scanner_rounded, size: 18),
              label: const Text('Scan Product'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: widget.onAddProduct,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Add Manually'),
            ),
          ),
        ],
      ],
    );

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        width >= 900 ? 24 : 16,
        18,
        width >= 900 ? 24 : 16,
        width >= 760 ? 28 : 96,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1240),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SaasPageHeader(
                title: 'Inventory',
                subtitle:
                    'Manage products, stock levels, expiry dates, and barcodes.',
                trailing: isWideHeader ? actionButtons : null,
              ),
              if (!isWideHeader) ...[
                const SizedBox(height: 14),
                actionButtons,
              ],
              const SizedBox(height: 18),

              // Inventory KPI Strip
              GridView(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: kpiColumns,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  mainAxisExtent: 128,
                ),
                children: [
                  SaasKpiCard(
                    title: 'Total Products',
                    value: '$totalProducts',
                    subtitle: '${widget.categories.length} categories',
                    icon: Icons.inventory_2_outlined,
                    accentColor: AppColors.primarySage,
                    badgeBg: AppColors.primarySageTint,
                    badgeTextColor: AppColors.primarySageDark,
                  ),
                  SaasKpiCard(
                    title: 'Stock Units',
                    value: '$totalStockUnits',
                    subtitle: '$inStockCount healthy SKUs',
                    icon: Icons.layers_outlined,
                    accentColor: AppColors.successGreen,
                    badgeBg: AppColors.successGreenLight,
                    badgeTextColor: AppColors.successGreen,
                  ),
                  SaasKpiCard(
                    title: 'Low-Stock Alerts',
                    value: '$lowStockCount',
                    subtitle: outStockCount > 0
                        ? '$outStockCount out of stock'
                        : 'Restock watch',
                    icon: Icons.warning_amber_rounded,
                    accentColor: lowStockCount > 0
                        ? AppColors.warningAmber
                        : AppColors.successGreen,
                    badgeBg: lowStockCount > 0
                        ? AppColors.warningAmberLight
                        : AppColors.successGreenLight,
                    badgeTextColor: lowStockCount > 0
                        ? AppColors.warningAmber
                        : AppColors.successGreen,
                  ),
                  SaasKpiCard(
                    title: 'Inventory Value',
                    value: rs(totalInventoryValue),
                    subtitle: 'Retail valuation',
                    icon: Icons.account_balance_wallet_outlined,
                    accentColor: AppColors.secondaryPink,
                    badgeBg: AppColors.secondaryPink.withAlpha(32),
                    badgeTextColor: AppColors.secondaryPink,
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // Search & Filter Toolbar
              SaasCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _searchController,
                            onChanged: (val) {
                              setState(() {
                                _searchQuery = val.trim();
                              });
                            },
                            decoration: InputDecoration(
                              hintText:
                                  'Search name, brand, flavor or barcode...',
                              prefixIcon: const Icon(Icons.search_rounded,
                                  color: AppColors.textMuted),
                              suffixIcon: _searchQuery.isNotEmpty
                                  ? IconButton(
                                      icon: const Icon(Icons.clear_rounded,
                                          color: AppColors.textMuted),
                                      onPressed: () {
                                        _searchController.clear();
                                        setState(() {
                                          _searchQuery = '';
                                        });
                                      },
                                    )
                                  : null,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        PopupMenuButton<String>(
                          tooltip: 'Sort products',
                          color: AppColors.surfaceCreamLight,
                          initialValue: _sortBy,
                          onSelected: (v) => setState(() => _sortBy = v),
                          itemBuilder: (ctx) => const [
                            PopupMenuItem(
                                value: 'Low stock first',
                                child: Text('Low stock first')),
                            PopupMenuItem(
                                value: 'Expiring first',
                                child: Text('Expiring first')),
                            PopupMenuItem(
                                value: 'Name A-Z', child: Text('Name A-Z')),
                            PopupMenuItem(
                                value: 'Price (high to low)',
                                child: Text('Price (high to low)')),
                          ],
                          child: Container(
                            constraints: const BoxConstraints(minHeight: 48),
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceCreamLight,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: SaasStyle.border),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.sort_rounded,
                                    size: 18, color: AppColors.primarySageDark),
                                if (width >= 520) ...[
                                  const SizedBox(width: 6),
                                  Text(
                                    _sortBy,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textCharcoal,
                                    ),
                                  ),
                                ],
                                const SizedBox(width: 2),
                                const Icon(Icons.keyboard_arrow_down_rounded,
                                    size: 18, color: AppColors.textMuted),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _categoryChip('All Categories', 'All'),
                          const SizedBox(width: 6),
                          for (final cat in widget.categories) ...[
                            _categoryChip(cat, cat),
                            const SizedBox(width: 6),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _statusFilterChip(
                              'All Status ($totalProducts)', 'All'),
                          const SizedBox(width: 6),
                          _statusFilterChip(
                            'In Stock ($inStockCount)',
                            'In Stock',
                            dotColor: AppColors.successGreen,
                          ),
                          const SizedBox(width: 6),
                          _statusFilterChip(
                            'Low Stock ($lowStockCount)',
                            'Low Stock',
                            dotColor: AppColors.warningAmber,
                          ),
                          const SizedBox(width: 6),
                          _statusFilterChip(
                            'Out of Stock ($outStockCount)',
                            'Out of Stock',
                            dotColor: AppColors.errorRed,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Results Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Showing ${filtered.length} ${filtered.length == 1 ? 'product' : 'products'}',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textMuted,
                    ),
                  ),
                  if (_searchQuery.isNotEmpty ||
                      _selectedCategory != 'All' ||
                      _selectedStatus != 'All')
                    TextButton.icon(
                      onPressed: () {
                        _searchController.clear();
                        setState(() {
                          _searchQuery = '';
                          _selectedCategory = 'All';
                          _selectedStatus = 'All';
                        });
                      },
                      icon: const Icon(Icons.filter_alt_off_outlined, size: 16),
                      label: const Text('Clear filters'),
                    ),
                ],
              ),
              const SizedBox(height: 8),

              // Catalog Content or Empty State
              if (widget.products.isEmpty)
                SaasEmptyState(
                  icon: Icons.inventory_2_outlined,
                  title: 'No products yet',
                  message:
                      'Scan a barcode or add your first product manually to start tracking stock and sales.',
                  action: Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    alignment: WrapAlignment.center,
                    children: [
                      ElevatedButton.icon(
                        onPressed: widget.onScanProduct ?? widget.onAddProduct,
                        icon: const Icon(Icons.qr_code_scanner_rounded,
                            size: 18),
                        label: const Text('Scan Product'),
                      ),
                      OutlinedButton.icon(
                        onPressed: widget.onAddProduct,
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: const Text('Add Product Manually'),
                      ),
                    ],
                  ),
                )
              else if (filtered.isEmpty)
                SaasEmptyState(
                  icon: Icons.search_off_rounded,
                  title: 'No matching products',
                  message: _searchQuery.isNotEmpty
                      ? 'No products match "$_searchQuery". Try another keyword or reset filters.'
                      : 'No products currently fit the selected category or stock filter.',
                  action: OutlinedButton(
                    onPressed: () {
                      _searchController.clear();
                      setState(() {
                        _searchQuery = '';
                        _selectedCategory = 'All';
                        _selectedStatus = 'All';
                      });
                    },
                    child: const Text('Reset All Filters'),
                  ),
                )
              else if (isDesktopTable)
                _buildDesktopTable(filtered)
              else
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: filtered.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final product = filtered[index];
                    return FadeSlideIn(
                      delayMs: index < 8 ? index * 35 : 0,
                      child: Dismissible(
                        key: ValueKey(product.id),
                        direction: DismissDirection.horizontal,
                        confirmDismiss: (dir) async {
                          if (dir == DismissDirection.startToEnd) {
                            widget.onEditProduct(product);
                            return false;
                          }
                          return true;
                        },
                        onDismissed: (_) => widget.onDeleteProduct(product.id),
                        background: _swipeBg(Icons.edit_outlined, 'Edit',
                            AppColors.primarySage, Alignment.centerLeft),
                        secondaryBackground: _swipeBg(Icons.delete_outline,
                            'Delete', AppColors.errorRed, Alignment.centerRight),
                        child: ProductItemCard(
                          product: product,
                          onEdit: () => widget.onEditProduct(product),
                          onDelete: () => _confirmDelete(product),
                        ),
                      ),
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDesktopTable(List<Product> filtered) {
    return SaasCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
            decoration: const BoxDecoration(
              color: AppColors.surfaceCreamLight,
              borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
              border: Border(bottom: BorderSide(color: SaasStyle.border)),
            ),
            child: const Row(
              children: [
                Expanded(
                  flex: 4,
                  child: Text(
                    'PRODUCT',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    'CATEGORY',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    'EXPIRY',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    'PRICE',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    'STOCK',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
                SizedBox(
                  width: 96,
                  child: Text(
                    'ACTIONS',
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
              ],
            ),
          ),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: filtered.length,
            separatorBuilder: (_, _) =>
                const Divider(height: 1, color: SaasStyle.border),
            itemBuilder: (context, index) {
              final product = filtered[index];
              final status = _stockStatusInfo(product);
              final days = product.daysToExpiry;
              Widget expiryWidget;
              if (days == null) {
                expiryWidget = const Text(
                  '—',
                  style: TextStyle(fontSize: 12, color: AppColors.textSubtle),
                );
              } else if (days < 0) {
                expiryWidget = const SaasStatusBadge(
                  label: 'Expired',
                  backgroundColor: AppColors.errorRedLight,
                  foregroundColor: AppColors.errorRed,
                  icon: Icons.event_busy,
                );
              } else if (days <= 60) {
                expiryWidget = SaasStatusBadge(
                  label: days == 0 ? 'Today' : 'In $days d',
                  backgroundColor: AppColors.warningAmberLight,
                  foregroundColor: AppColors.warningAmber,
                  icon: Icons.schedule,
                );
              } else {
                expiryWidget = Text(
                  fmtDate(product.expiryDate!),
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textMuted,
                  ),
                );
              }

              return Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                child: Row(
                  children: [
                    Expanded(
                      flex: 4,
                      child: Row(
                        children: [
                          _ProductThumbnail(product: product, size: 42),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  product.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textCharcoal,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Row(
                                  children: [
                                    if (product.detailsLine.isNotEmpty)
                                      Flexible(
                                        child: Text(
                                          product.detailsLine,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 11.5,
                                            color: AppColors.textMuted,
                                          ),
                                        ),
                                      ),
                                    if (product.barcode != null &&
                                        product.barcode!.trim().isNotEmpty) ...[
                                      if (product.detailsLine.isNotEmpty)
                                        const Text(
                                          ' · ',
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            color: AppColors.textSubtle,
                                          ),
                                        ),
                                      Icon(
                                        Icons.qr_code_2_rounded,
                                        size: 13,
                                        color: AppColors.textSubtle,
                                      ),
                                      const SizedBox(width: 3),
                                      Text(
                                        product.barcode!.trim(),
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: AppColors.textSubtle,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: SaasStatusBadge(
                          label: product.category,
                          backgroundColor: AppColors.primarySageTint,
                          foregroundColor: AppColors.primarySageDark,
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: expiryWidget,
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: Text(
                        rs(product.price),
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textCharcoal,
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SaasStatusBadge(
                              label: status.$3,
                              backgroundColor: status.$1,
                              foregroundColor: status.$2,
                              icon: status.$4,
                            ),
                            if (product.hasSizeVariants) ...[
                              const SizedBox(height: 4),
                              Text(
                                product.sizeSummaryLine,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 96,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          IconButton(
                            tooltip: 'Edit ${product.name}',
                            icon: const Icon(
                              Icons.edit_outlined,
                              size: 18,
                              color: AppColors.primarySageDark,
                            ),
                            onPressed: () => widget.onEditProduct(product),
                          ),
                          IconButton(
                            tooltip: 'Delete ${product.name}',
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              size: 18,
                              color: AppColors.errorRed,
                            ),
                            onPressed: () => _confirmDelete(product),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  (Color, Color, String, IconData) _stockStatusInfo(Product product) {
    if (product.isOutOfStock) {
      return (
        AppColors.errorRedLight,
        AppColors.errorRed,
        'Out of stock',
        Icons.error_outline_rounded,
      );
    }
    if (product.isLowStock) {
      return (
        AppColors.warningAmberLight,
        AppColors.warningAmber,
        'Low (${product.quantity})',
        Icons.warning_amber_rounded,
      );
    }
    return (
      AppColors.successGreenLight,
      AppColors.successGreen,
      'In stock (${product.quantity})',
      Icons.check_circle_outline_rounded,
    );
  }

  Widget _swipeBg(IconData icon, String label, Color color, Alignment align) {
    return Container(
      alignment: align,
      padding: const EdgeInsets.symmetric(horizontal: 22),
      decoration: BoxDecoration(
        color: color.withAlpha(60),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color),
          const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(color: color, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }

  Widget _categoryChip(String label, String categoryValue) {
    final isSelected = _selectedCategory == categoryValue;
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () {
        setState(() {
          _selectedCategory = categoryValue;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primarySage : AppColors.surfaceWhite,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isSelected ? AppColors.primarySage : AppColors.borderSubtle,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
            color: isSelected ? AppColors.onAccent : AppColors.textCharcoal,
          ),
        ),
      ),
    );
  }

  Widget _statusFilterChip(String label, String filterValue,
      {Color? dotColor}) {
    final isSelected = _selectedStatus == filterValue;
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () {
        setState(() {
          _selectedStatus = filterValue;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primarySageDark
              : AppColors.surfaceCreamLight,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isSelected
                ? AppColors.primarySageDark
                : AppColors.borderSubtle,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (dotColor != null) ...[
              Icon(Icons.circle, size: 7, color: dotColor),
              const SizedBox(width: 5),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                color: isSelected ? AppColors.onAccent : AppColors.textCharcoal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProductThumbnail extends StatelessWidget {
  final Product product;
  final double size;

  const _ProductThumbnail({required this.product, this.size = 46});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.primarySageTint,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: SaasStyle.border),
      ),
      child: (product.imageUrl != null && product.imageUrl!.trim().isNotEmpty)
          ? Image.network(
              product.imageUrl!,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => Icon(
                categoryIcon(product.category),
                color: AppColors.primarySage,
                size: size * 0.48,
              ),
            )
          : Icon(
              categoryIcon(product.category),
              color: AppColors.primarySage,
              size: size * 0.48,
            ),
    );
  }
}

/// Product row: name, brand/flavor/size, category, expiry chip, price,
/// quantity and a stock status badge. Edit/Delete live in a menu.
class ProductItemCard extends StatelessWidget {
  final Product product;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const ProductItemCard({
    super.key,
    required this.product,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    Color statusBg;
    Color statusColor;
    String statusLabel;
    IconData statusIcon;

    if (product.isOutOfStock) {
      statusBg = AppColors.errorRedLight;
      statusColor = AppColors.errorRed;
      statusLabel = 'Out of stock';
      statusIcon = Icons.error_outline_rounded;
    } else if (product.isLowStock) {
      statusBg = AppColors.warningAmberLight;
      statusColor = AppColors.warningAmber;
      statusLabel = 'Low (${product.quantity} left)';
      statusIcon = Icons.warning_amber_rounded;
    } else {
      statusBg = AppColors.successGreenLight;
      statusColor = AppColors.successGreen;
      statusLabel = 'In stock (${product.quantity})';
      statusIcon = Icons.check_circle_outline_rounded;
    }

    // Expiry chip
    Widget? expiryChip;
    final days = product.daysToExpiry;
    if (days != null) {
      if (days < 0) {
        expiryChip = const SaasStatusBadge(
          label: 'Expired',
          backgroundColor: AppColors.errorRedLight,
          foregroundColor: AppColors.errorRed,
          icon: Icons.event_busy,
        );
      } else if (days <= 60) {
        expiryChip = SaasStatusBadge(
          label: days == 0
              ? 'Expires today'
              : 'Expires in $days ${days == 1 ? 'day' : 'days'}',
          backgroundColor: AppColors.warningAmberLight,
          foregroundColor: AppColors.warningAmber,
          icon: Icons.schedule,
        );
      } else {
        expiryChip = Text(
          'Exp ${fmtDate(product.expiryDate!)}',
          style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
        );
      }
    }

    final details = product.detailsLine;

    return SaasCard(
      padding: const EdgeInsets.fromLTRB(14, 14, 8, 12),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _ProductThumbnail(product: product, size: 48),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textCharcoal,
                      ),
                    ),
                    if (details.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        details,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                    if (product.description != null &&
                        product.description!.trim().isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        product.description!.trim(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.textSubtle,
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        SaasStatusBadge(
                          label: product.category,
                          backgroundColor: AppColors.primarySageTint,
                          foregroundColor: AppColors.primarySageDark,
                        ),
                        if (product.barcode != null &&
                            product.barcode!.trim().isNotEmpty)
                          SaasStatusBadge(
                            label: product.barcode!.trim(),
                            backgroundColor: AppColors.surfaceCreamLight,
                            foregroundColor: AppColors.textMuted,
                            icon: Icons.qr_code_2_rounded,
                          ),
                        ?expiryChip,
                      ],
                    ),
                    if (product.hasSizeVariants) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 5,
                        runSpacing: 5,
                        children: product.sizeStock!.entries.map((e) {
                          final isOut = e.value <= 0;
                          final isLow =
                              e.value > 0 && e.value <= product.minStockLevel;
                          final bg = isOut
                              ? AppColors.errorRedLight
                              : (isLow
                                  ? AppColors.warningAmberLight
                                  : AppColors.surfaceCreamLight);
                          final fg = isOut
                              ? AppColors.errorRed
                              : (isLow
                                  ? AppColors.warningAmber
                                  : AppColors.textCharcoal);
                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: bg,
                              borderRadius: BorderRadius.circular(7),
                              border: Border.all(
                                color: isOut
                                    ? AppColors.errorRed.withAlpha(90)
                                    : (isLow
                                        ? AppColors.warningAmber.withAlpha(90)
                                        : SaasStyle.border),
                              ),
                            ),
                            child: Text(
                              '${e.key}: ${e.value}',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: fg,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ],
                ),
              ),
              PopupMenuButton<String>(
                tooltip: 'Product actions',
                color: AppColors.surfaceCreamLight,
                icon: const Icon(Icons.more_vert_rounded,
                    color: AppColors.textMuted),
                onSelected: (v) {
                  if (v == 'edit') onEdit();
                  if (v == 'delete') onDelete();
                },
                itemBuilder: (ctx) => const [
                  PopupMenuItem(
                    value: 'edit',
                    child: Row(children: [
                      Icon(Icons.edit_outlined,
                          size: 18, color: AppColors.primarySage),
                      SizedBox(width: 10),
                      Text('Edit'),
                    ]),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: Row(children: [
                      Icon(Icons.delete_outline_rounded,
                          size: 18, color: AppColors.errorRed),
                      SizedBox(width: 10),
                      Text('Delete'),
                    ]),
                  ),
                ],
              ),
            ],
          ),
          const Divider(color: SaasStyle.border, height: 20),
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: SizedBox(
              width: double.infinity,
              child: Wrap(
                spacing: 10,
                runSpacing: 8,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    rs(product.price),
                    style: const TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textCharcoal,
                    ),
                  ),
                  SaasStatusBadge(
                    label: statusLabel,
                    backgroundColor: statusBg,
                    foregroundColor: statusColor,
                    icon: statusIcon,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Form dialog for adding, scanning/reviewing, or editing a product.
class ProductFormDialog extends StatefulWidget {
  final Product? existingProduct;
  final BarcodeLookupResult? scannedPrefill;
  final String? initialBarcode;
  final String? defaultCategory;
  final List<String> availableCategories;
  final bool allowSizeVariants;
  final Product? Function(String barcode, {String? excludeId})?
      findDuplicateBarcode;
  final Function(Product) onSave;

  const ProductFormDialog({
    super.key,
    this.existingProduct,
    this.scannedPrefill,
    this.initialBarcode,
    this.defaultCategory,
    this.availableCategories = kDefaultCategories,
    this.allowSizeVariants = false,
    this.findDuplicateBarcode,
    required this.onSave,
  });

  @override
  State<ProductFormDialog> createState() => _ProductFormDialogState();
}

class _ProductFormDialogState extends State<ProductFormDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _brandController;
  late final TextEditingController _barcodeController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _priceController;
  late final TextEditingController _quantityController;
  late final TextEditingController _minStockController;
  late final TextEditingController _flavorController;
  late final TextEditingController _sizeController;
  late final TextEditingController _purchaseController;
  late final TextEditingController _batchController;
  final TextEditingController _customSizeController = TextEditingController();

  late List<String> _categories;
  late String _category;
  String? _imageUrl;
  DateTime? _expiry;
  bool _showMore = false;
  bool _useSizeVariants = false;
  final Map<String, TextEditingController> _sizeQtyControllers = {};
  String? _sizeError;

  bool get _isSupplement => kSupplementCategories.contains(_category);
  bool get _showSizeVariantOption =>
      widget.allowSizeVariants ||
      (widget.existingProduct?.hasSizeVariants ?? false);

  int get _variantTotalQty {
    var total = 0;
    for (final c in _sizeQtyControllers.values) {
      final n = int.tryParse(c.text.trim()) ?? 0;
      if (n > 0) total += n;
    }
    return total;
  }

  void _toggleSize(String size) {
    setState(() {
      _sizeError = null;
      if (_sizeQtyControllers.containsKey(size)) {
        _sizeQtyControllers.remove(size)?.dispose();
      } else {
        _sizeQtyControllers[size] = TextEditingController(text: '0');
      }
    });
  }

  void _addCustomSize() {
    final clean = _customSizeController.text.trim();
    if (clean.isEmpty) return;
    final exists = _sizeQtyControllers.keys
        .any((k) => k.toLowerCase() == clean.toLowerCase());
    if (exists) {
      _customSizeController.clear();
      return;
    }
    setState(() {
      _sizeError = null;
      _sizeQtyControllers[clean] = TextEditingController(text: '0');
      _customSizeController.clear();
    });
  }

  @override
  void initState() {
    super.initState();
    final p = widget.existingProduct;
    final scan = widget.scannedPrefill;
    _categories = List<String>.from(
      widget.availableCategories.isNotEmpty
          ? widget.availableCategories
          : kDefaultCategories,
    );
    if (p != null &&
        p.category.trim().isNotEmpty &&
        !_categories.any((c) => c.toLowerCase() == p.category.toLowerCase())) {
      _categories.add(p.category.trim());
    }
    _nameController =
        TextEditingController(text: p?.name ?? scan?.name ?? '');
    _brandController =
        TextEditingController(text: p?.brand ?? scan?.brand ?? '');
    _barcodeController = TextEditingController(
      text: p?.barcode ?? scan?.barcode ?? widget.initialBarcode ?? '',
    );
    _descriptionController = TextEditingController(
      text: p?.description ?? scan?.description ?? '',
    );
    _priceController = TextEditingController(
      text: p != null ? _plain(p.price) : '',
    );
    _quantityController = TextEditingController(
      text: p != null ? p.quantity.toString() : '',
    );
    _minStockController = TextEditingController(
      text: p != null ? p.minStockLevel.toString() : '5',
    );
    _flavorController = TextEditingController(text: p?.flavor ?? '');
    _sizeController =
        TextEditingController(text: p?.size ?? scan?.size ?? '');
    _purchaseController = TextEditingController(
      text: p?.purchasePrice != null ? _plain(p!.purchasePrice!) : '',
    );
    _batchController = TextEditingController(text: p?.batchNumber ?? '');
    if (p != null && p.hasSizeVariants) {
      _useSizeVariants = true;
      p.sizeStock!.forEach((k, v) {
        _sizeQtyControllers[k] = TextEditingController(text: '$v');
      });
    }
    _imageUrl = p?.imageUrl ?? scan?.imageUrl;
    _expiry = p?.expiryDate;
    _category = p?.category ??
        ((scan?.category != null && _categories.contains(scan!.category))
            ? scan.category!
            : (_categories.contains(widget.defaultCategory)
                ? widget.defaultCategory!
                : _categories.first));
    _showMore = (p?.purchasePrice != null) ||
        ((p?.batchNumber ?? '').isNotEmpty) ||
        ((p?.description ?? '').isNotEmpty) ||
        (scan != null) ||
        (!_isSupplement &&
            (((p?.flavor ?? '').isNotEmpty) ||
                ((p?.size ?? scan?.size ?? '').isNotEmpty) ||
                p?.expiryDate != null));
  }

  static String _plain(double v) =>
      v % 1 == 0 ? v.toStringAsFixed(0) : v.toStringAsFixed(2);

  @override
  void dispose() {
    _nameController.dispose();
    _brandController.dispose();
    _barcodeController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _quantityController.dispose();
    _minStockController.dispose();
    _flavorController.dispose();
    _sizeController.dispose();
    _purchaseController.dispose();
    _batchController.dispose();
    _customSizeController.dispose();
    for (final c in _sizeQtyControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickExpiry() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _expiry ?? now.add(const Duration(days: 365)),
      firstDate: DateTime(now.year - 2),
      lastDate: DateTime(now.year + 10),
      helpText: 'Expiry date',
    );
    if (picked != null) setState(() => _expiry = picked);
  }

  String? _optional(TextEditingController c) {
    final t = c.text.trim();
    return t.isEmpty ? null : t;
  }

  String? _numberValidator(String? val,
      {required String label, bool integer = false}) {
    if (val == null || val.trim().isEmpty) return '$label cannot be empty';
    final parsed =
        integer ? int.tryParse(val.trim()) : double.tryParse(val.trim());
    if (parsed == null) {
      return integer
          ? 'Please enter a whole number'
          : 'Please enter a valid number';
    }
    if (parsed < 0) return '$label cannot be negative';
    return null;
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Map<String, int>? sizeStock;
    int finalQuantity;
    if (_showSizeVariantOption && _useSizeVariants) {
      if (_sizeQtyControllers.isEmpty) {
        setState(() => _sizeError = 'Select or add at least one size.');
        return;
      }
      sizeStock = <String, int>{};
      var sum = 0;
      for (final entry in _sizeQtyControllers.entries) {
        final q = int.tryParse(entry.value.text.trim()) ?? -1;
        if (q < 0) {
          setState(
            () => _sizeError =
                'Enter a valid non-negative quantity for ${entry.key}.',
          );
          return;
        }
        sizeStock[entry.key] = q;
        sum += q;
      }
      finalQuantity = sum;
    } else {
      finalQuantity = int.parse(_quantityController.text.trim());
    }

    final purchaseText = _purchaseController.text.trim();

    final product = Product(
      id: widget.existingProduct?.id ??
          DateTime.now().millisecondsSinceEpoch.toString(),
      name: _nameController.text.trim(),
      brand: _brandController.text.trim(),
      category: _category,
      flavor: _optional(_flavorController),
      size: sizeStock != null ? null : _optional(_sizeController),
      barcode: _optional(_barcodeController),
      description: _optional(_descriptionController),
      imageUrl: _imageUrl,
      price: double.parse(_priceController.text.trim()),
      purchasePrice:
          purchaseText.isEmpty ? null : double.tryParse(purchaseText),
      quantity: finalQuantity,
      minStockLevel: int.parse(_minStockController.text.trim()),
      expiryDate: _expiry,
      batchNumber: _optional(_batchController),
      sizeStock: sizeStock,
    );

    widget.onSave(product);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.existingProduct != null;
    final scan = widget.scannedPrefill;

    return AlertDialog(
      scrollable: true,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      backgroundColor: AppColors.surfaceWhite,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: SaasStyle.border),
      ),
      title: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppColors.primarySageTint,
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: SaasStyle.border),
            ),
            child: Icon(
              isEditing
                  ? Icons.edit_note_rounded
                  : (scan != null
                      ? Icons.qr_code_scanner_rounded
                      : Icons.add_box_outlined),
              size: 20,
              color: AppColors.primarySage,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              isEditing
                  ? 'Edit Product'
                  : (scan != null
                      ? 'Review Scanned Product'
                      : 'Add New Product'),
              style: const TextStyle(
                color: AppColors.textCharcoal,
                fontWeight: FontWeight.w700,
                fontSize: 18,
              ),
            ),
          ),
        ],
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (scan != null) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.primarySageTint,
                    borderRadius: BorderRadius.circular(14),
                    border:
                        Border.all(color: AppColors.primarySage.withAlpha(80)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.auto_awesome_rounded,
                          size: 18, color: AppColors.primarySageDark),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Loaded from ${scan.source ?? 'product database'}. Review details and enter your prices, stock, and expiry.',
                          style: const TextStyle(
                            fontSize: 11.5,
                            height: 1.4,
                            color: AppColors.primarySageDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
              ],
              if (_imageUrl != null && _imageUrl!.trim().isNotEmpty) ...[
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceCreamLight,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: SaasStyle.border),
                  ),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.network(
                          _imageUrl!,
                          width: 56,
                          height: 56,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              Container(
                            width: 56,
                            height: 56,
                            color: AppColors.primarySageTint,
                            child: const Icon(
                              Icons.image_not_supported_outlined,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text(
                          'Product image attached',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textCharcoal,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Remove image',
                        icon: const Icon(Icons.close_rounded,
                            size: 18, color: AppColors.textMuted),
                        onPressed: () => setState(() => _imageUrl = null),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
              ],
            const Text(
              'Category',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: _categories.map((cat) {
                final selected = _category == cat;
                return InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => setState(() => _category = cat),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: selected
                          ? AppColors.primarySage
                          : AppColors.lightGreenAccent,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: selected
                            ? AppColors.primarySage
                            : AppColors.primarySageTint,
                      ),
                    ),
                    child: Text(
                      cat,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight:
                            selected ? FontWeight.bold : FontWeight.w500,
                        color: selected
                            ? AppColors.onAccent
                            : AppColors.primarySageDark,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),

            TextFormField(
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Product name *',
                hintText: 'e.g. Product name',
              ),
              validator: (val) => (val == null || val.trim().isEmpty)
                  ? 'Product name cannot be empty'
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _brandController,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Brand *',
                hintText: 'e.g. Brand name',
              ),
              validator: (val) => (val == null || val.trim().isEmpty)
                  ? 'Brand cannot be empty'
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _barcodeController,
              decoration: const InputDecoration(
                labelText: 'Barcode / QR code',
                hintText: 'Optional (scanned automatically)',
                prefixIcon: Icon(Icons.qr_code_2, size: 20),
              ),
              validator: (val) {
                final code = normalizeBarcode(val);
                if (code.isEmpty || widget.findDuplicateBarcode == null) {
                  return null;
                }
                final dup = widget.findDuplicateBarcode!(
                  code,
                  excludeId: widget.existingProduct?.id,
                );
                if (dup != null) {
                  return 'Already used by "${dup.name}"';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            if (scan != null ||
                _descriptionController.text.trim().isNotEmpty) ...[
              TextFormField(
                controller: _descriptionController,
                maxLines: 2,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  hintText: 'Product details or ingredients',
                ),
              ),
              const SizedBox(height: 12),
            ],

            // Supplement-only fields
            if (_isSupplement) ...[
              TextFormField(
                controller: _flavorController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Flavor',
                  hintText: 'e.g. Chocolate',
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _sizeController,
                decoration: const InputDecoration(
                  labelText: 'Size / weight',
                  hintText: 'e.g. 2kg or 300g',
                ),
              ),
              const SizedBox(height: 12),
              InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: _pickExpiry,
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: 'Expiry date',
                    suffixIcon: _expiry == null
                        ? const Icon(Icons.calendar_today_outlined, size: 20)
                        : IconButton(
                            icon: const Icon(Icons.clear, size: 20),
                            tooltip: 'Clear date',
                            onPressed: () => setState(() => _expiry = null),
                          ),
                  ),
                  child: Text(
                    _expiry == null ? 'Tap to choose' : fmtDate(_expiry!),
                    style: TextStyle(
                      color: _expiry == null
                          ? AppColors.textSubtle
                          : AppColors.textCharcoal,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],

            TextFormField(
              controller: _priceController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Selling price (Rs.) *',
                hintText: 'e.g. 22000',
                prefixText: 'Rs. ',
              ),
              validator: (v) => _numberValidator(v, label: 'Price'),
            ),
            const SizedBox(height: 12),
            if (_showSizeVariantOption) ...[
              Material(
                color: AppColors.surfaceCreamLight,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: const BorderSide(color: SaasStyle.border),
                ),
                clipBehavior: Clip.antiAlias,
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  child: SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    title: const Text(
                      'Enable size variants',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textCharcoal,
                      ),
                    ),
                    subtitle: const Text(
                      'Track stock separately per size (e.g. S, M, L, XL)',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.textMuted,
                      ),
                    ),
                    value: _useSizeVariants,
                    activeThumbColor: AppColors.primarySage,
                    onChanged: (enabled) {
                      setState(() {
                        _sizeError = null;
                        _useSizeVariants = enabled;
                        if (enabled && _sizeQtyControllers.isEmpty) {
                          for (final s in ['S', 'M', 'L', 'XL']) {
                            _sizeQtyControllers[s] =
                                TextEditingController(text: '0');
                          }
                        }
                      });
                    },
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
            if (_showSizeVariantOption && _useSizeVariants) ...[
              const Text(
                'Sizes',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final s in {
                    ...kDefaultClothingSizes,
                    ..._sizeQtyControllers.keys,
                  })
                    FilterChip(
                      label: Text(s),
                      selected: _sizeQtyControllers.containsKey(s),
                      selectedColor: AppColors.primarySage,
                      backgroundColor: AppColors.surfaceCreamLight,
                      checkmarkColor: AppColors.onAccent,
                      labelStyle: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: _sizeQtyControllers.containsKey(s)
                            ? AppColors.onAccent
                            : AppColors.textCharcoal,
                      ),
                      side: BorderSide(
                        color: _sizeQtyControllers.containsKey(s)
                            ? AppColors.primarySage
                            : SaasStyle.border,
                      ),
                      onSelected: (_) => _toggleSize(s),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _customSizeController,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(
                        isDense: true,
                        labelText: 'Add custom size',
                        hintText: 'e.g. 32W, 42, 3XL',
                      ),
                      onSubmitted: (_) => _addCustomSize(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: _addCustomSize,
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Add'),
                  ),
                ],
              ),
              if (_sizeQtyControllers.isNotEmpty) ...[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: _sizeQtyControllers.entries.map((entry) {
                    return SizedBox(
                      width: 96,
                      child: TextFormField(
                        controller: entry.value,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          isDense: true,
                          labelText: entry.key,
                          hintText: '0',
                        ),
                        onChanged: (_) => setState(() => _sizeError = null),
                        validator: (v) => _numberValidator(
                          v,
                          label: entry.key,
                          integer: true,
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 8),
                Text(
                  'Total stock across sizes: $_variantTotalQty',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primarySageDark,
                  ),
                ),
              ],
              if (_sizeError != null) ...[
                const SizedBox(height: 6),
                Text(
                  _sizeError!,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.errorRed,
                  ),
                ),
              ],
            ] else
              TextFormField(
                controller: _quantityController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Quantity *',
                  hintText: 'e.g. 15 (enter 0 if out of stock)',
                ),
                validator: (v) =>
                    _numberValidator(v, label: 'Quantity', integer: true),
              ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _minStockController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Low-stock limit *',
                hintText: 'e.g. 5 (alert at or below this)',
              ),
              validator: (v) =>
                  _numberValidator(v, label: 'Low-stock limit', integer: true),
            ),
            const SizedBox(height: 8),

            // Collapsed extra details
            InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => setState(() => _showMore = !_showMore),
              child: Container(
                constraints: const BoxConstraints(minHeight: 48),
                child: Row(
                  children: [
                    Icon(
                      _showMore ? Icons.expand_less : Icons.expand_more,
                      color: AppColors.primarySageDark,
                    ),
                    const SizedBox(width: 6),
                    const Flexible(
                      child: Text(
                        'More details (optional)',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primarySageDark,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (_showMore) ...[
              const SizedBox(height: 4),
              if (!_isSupplement) ...[
                TextFormField(
                  controller: _flavorController,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Variant / flavor',
                    hintText: 'e.g. Mint, Black, Classic',
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _sizeController,
                  decoration: const InputDecoration(
                    labelText: 'Size / weight',
                    hintText: 'e.g. 500ml, 1kg, Medium',
                  ),
                ),
                const SizedBox(height: 12),
                InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: _pickExpiry,
                  child: InputDecorator(
                    decoration: InputDecoration(
                      labelText: 'Expiry date',
                      suffixIcon: _expiry == null
                          ? const Icon(Icons.calendar_today_outlined, size: 20)
                          : IconButton(
                              icon: const Icon(Icons.clear, size: 20),
                              tooltip: 'Clear date',
                              onPressed: () => setState(() => _expiry = null),
                            ),
                    ),
                    child: Text(
                      _expiry == null ? 'Tap to choose' : fmtDate(_expiry!),
                      style: TextStyle(
                        color: _expiry == null
                            ? AppColors.textSubtle
                            : AppColors.textCharcoal,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              TextFormField(
                controller: _purchaseController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Purchase price (Rs.)',
                  hintText: 'what you paid per unit',
                  prefixText: 'Rs. ',
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return null;
                  return _numberValidator(v, label: 'Purchase price');
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _batchController,
                decoration: const InputDecoration(
                  labelText: 'Batch number',
                  hintText: 'e.g. WP-2026-01',
                ),
              ),
              if (scan == null &&
                  _descriptionController.text.trim().isEmpty) ...[
                const SizedBox(height: 12),
                TextFormField(
                  controller: _descriptionController,
                  maxLines: 2,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Description',
                    hintText: 'Optional product notes',
                  ),
                ),
              ],
            ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text(
            'Cancel',
            style: TextStyle(color: AppColors.textMuted),
          ),
        ),
        ElevatedButton(
          onPressed: _submit,
          child: Text(isEditing
              ? 'Save Changes'
              : (scan != null ? 'Confirm & Save' : 'Add Product')),
        ),
      ],
    );
  }
}

// ============================================================================
// 3. SALES VIEW (TAB 2)
// ============================================================================

/// Sales screen: search products, add to cart, confirm sale, receipt and history.
class SalesView extends StatefulWidget {
  final List<Product> products;
  final List<Sale> sales;
  final String shopName;
  final List<String> categories;
  final Future<Sale> Function(List<SaleItem> items, double discountPercent)
      onConfirmSale;
  final VoidCallback onLoadSamples;
  final VoidCallback? onLoadDemoData;
  final VoidCallback? onRemoveDemoData;
  final VoidCallback onClearSales;

  const SalesView({
    super.key,
    required this.products,
    required this.sales,
    this.shopName = 'StockPilot',
    this.categories = kDefaultCategories,
    required this.onConfirmSale,
    required this.onLoadSamples,
    this.onLoadDemoData,
    this.onRemoveDemoData,
    required this.onClearSales,
  });

  @override
  State<SalesView> createState() => _SalesViewState();
}

class _SalesViewState extends State<SalesView> {
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _discountController = TextEditingController();
  String _query = '';
  String _category = 'All';
  bool _showHistory = false;
  final Map<String, int> _cart = {}; // cartKey (productId or productId::size) -> quantity
  double _discount = 0; // percent

  static String _cartKey(String productId, String? size) =>
      (size != null && size.trim().isNotEmpty)
          ? '$productId::${size.trim()}'
          : productId;

  static ({String productId, String? size}) _parseCartKey(String key) {
    final sep = key.indexOf('::');
    if (sep == -1) return (productId: key, size: null);
    return (
      productId: key.substring(0, sep),
      size: key.substring(sep + 2),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    _discountController.dispose();
    super.dispose();
  }

  Product? _find(String id) {
    for (final p in widget.products) {
      if (p.id == id) return p;
    }
    return null;
  }

  List<({String key, Product product, String? size, int quantity})> get _lines {
    final out = <({String key, Product product, String? size, int quantity})>[];
    for (final e in _cart.entries) {
      final parsed = _parseCartKey(e.key);
      final p = _find(parsed.productId);
      if (p != null) {
        out.add((
          key: e.key,
          product: p,
          size: parsed.size,
          quantity: e.value,
        ));
      }
    }
    return out;
  }

  int _qtyInCartForProduct(String productId) {
    var total = 0;
    for (final l in _lines) {
      if (l.product.id == productId) total += l.quantity;
    }
    return total;
  }

  int get _unitCount => _lines.fold<int>(0, (sum, l) => sum + l.quantity);
  double get _subtotal =>
      _lines.fold<double>(0, (sum, l) => sum + l.product.price * l.quantity);
  double get _discountAmount => (_subtotal * _discount / 100).roundToDouble();
  double get _total => _subtotal - _discountAmount;

  void _say(String message) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _add(Product p, {String? size}) {
    if (p.hasSizeVariants && (size == null || size.trim().isEmpty)) {
      _pickSizeToAdd(p);
      return;
    }
    final cleanSize = p.hasSizeVariants ? size!.trim() : null;
    final key = _cartKey(p.id, cleanSize);
    final available = p.hasSizeVariants ? p.stockForSize(cleanSize) : p.quantity;
    final current = _cart[key] ?? 0;
    if (current >= available) {
      _say(
        cleanSize != null
            ? 'Only $available left in stock for Size $cleanSize'
            : 'Only $available left in stock',
      );
      return;
    }
    setState(() => _cart[key] = current + 1);
  }

  void _decrease(Product p, {String? size}) {
    final cleanSize = p.hasSizeVariants ? size?.trim() : null;
    final key = _cartKey(p.id, cleanSize);
    final current = _cart[key] ?? 0;
    setState(() {
      if (current <= 1) {
        _cart.remove(key);
      } else {
        _cart[key] = current - 1;
      }
    });
  }

  void _pickSizeToAdd(Product p) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surfaceWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        side: BorderSide(color: SaasStyle.border),
      ),
      builder: (sheetCtx) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: SaasStyle.border,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Select Size',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textCharcoal,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${p.name} · ${rs(p.price)}',
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: p.sizeStock!.entries.map((entry) {
                  final sizeName = entry.key;
                  final stock = entry.value;
                  final inCart = _cart[_cartKey(p.id, sizeName)] ?? 0;
                  final remaining = stock - inCart;
                  final disabled = remaining <= 0;
                  return InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: disabled
                        ? null
                        : () {
                            Navigator.pop(sheetCtx);
                            _add(p, size: sizeName);
                          },
                    child: Opacity(
                      opacity: disabled ? 0.45 : 1,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: inCart > 0
                              ? AppColors.primarySageTint
                              : AppColors.surfaceCreamLight,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: inCart > 0
                                ? AppColors.primarySage
                                : (stock <= p.minStockLevel && stock > 0
                                    ? AppColors.warningAmber
                                    : SaasStyle.border),
                          ),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              sizeName,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textCharcoal,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              stock == 0
                                  ? 'Out'
                                  : (inCart > 0
                                      ? '$remaining left ($inCart in cart)'
                                      : '$stock in stock'),
                              style: TextStyle(
                                fontSize: 10.5,
                                color: stock == 0
                                    ? AppColors.errorRed
                                    : (stock <= p.minStockLevel
                                        ? AppColors.warningAmber
                                        : AppColors.textMuted),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _clearCart() {
    setState(() {
      _cart.clear();
      _discount = 0;
      _discountController.clear();
    });
  }

  Future<void> _confirm() async {
    final lines = _lines;
    if (lines.isEmpty) return;
    for (final l in lines) {
      final available = l.product.hasSizeVariants
          ? l.product.stockForSize(l.size)
          : l.product.quantity;
      if (l.quantity > available) {
        _say(
          l.size != null
              ? 'Only $available ${l.product.name} (Size ${l.size}) in stock. Lower the quantity.'
              : 'Only $available ${l.product.name} in stock. Lower the quantity.',
        );
        return;
      }
    }
    final items = lines
        .map(
          (l) => SaleItem(
            productId: l.product.id,
            name: l.product.name,
            details: l.product.detailsLine,
            category: l.product.category,
            unitPrice: l.product.price,
            unitCost: l.product.purchasePrice,
            quantity: l.quantity,
            selectedSize: l.size,
          ),
        )
        .toList();
    try {
      final sale = await widget.onConfirmSale(items, _discount);
      if (!mounted) return;
      _clearCart();
      _showReceipt(sale, justCompleted: true);
    } on InsufficientStockException catch (e) {
      if (mounted) _say(e.message);
    } catch (e) {
      if (mounted) {
        _say('Could not save the sale. Check your internet and try again.');
      }
    }
  }

  void _confirmClear() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        backgroundColor: AppColors.surfaceWhite,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: SaasStyle.border),
        ),
        title: const Row(
          children: [
            Icon(Icons.delete_sweep_outlined,
                color: AppColors.errorRed, size: 22),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Clear sales history?',
                style: TextStyle(
                  color: AppColors.textCharcoal,
                  fontWeight: FontWeight.w700,
                  fontSize: 18,
                ),
              ),
            ),
          ],
        ),
        content: const Text(
          'This deletes all recorded sales and resets the Dashboard and Reports metrics. Product stock is not changed.',
          style: TextStyle(
            color: AppColors.textMuted,
            fontSize: 13.5,
            height: 1.45,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel',
                style: TextStyle(color: AppColors.textMuted)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.errorRed,
              foregroundColor: AppColors.onAccent,
            ),
            onPressed: () {
              Navigator.pop(ctx);
              widget.onClearSales();
            },
            child: const Text('Clear'),
          ),
        ],
      ),
    );
  }

  Widget _receiptRow(String label, String value,
      {bool bold = false, Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: bold ? 15 : 13,
              fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
              color: bold ? AppColors.textCharcoal : AppColors.textMuted,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: bold ? 17 : 13.5,
              fontWeight: bold ? FontWeight.w700 : FontWeight.w600,
              color: color ?? AppColors.textCharcoal,
            ),
          ),
        ],
      ),
    );
  }

  void _showReceipt(Sale sale, {bool justCompleted = false}) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        backgroundColor: AppColors.surfaceWhite,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: SaasStyle.border),
        ),
        title: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AppColors.successGreenLight,
                borderRadius: BorderRadius.circular(11),
              ),
              child: const Icon(Icons.check_circle_rounded,
                  color: AppColors.successGreen, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                justCompleted ? 'Sale complete' : 'Sale #${sale.number}',
                style: const TextStyle(
                  color: AppColors.textCharcoal,
                  fontWeight: FontWeight.w700,
                  fontSize: 18,
                ),
              ),
            ),
          ],
        ),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SaasStatusBadge(
                label:
                    '${widget.shopName} · Receipt #${sale.number} · ${fmtDateTime(sale.date)}',
                backgroundColor: AppColors.surfaceCreamLight,
                foregroundColor: AppColors.textMuted,
                icon: Icons.receipt_long_rounded,
              ),
              if (sale.paymentMethod != null &&
                  sale.paymentMethod!.trim().isNotEmpty) ...[
                const SizedBox(height: 8),
                SaasStatusBadge(
                  label: 'Paid via ${sale.paymentMethod!.trim()}',
                  backgroundColor: AppColors.primarySageTint,
                  foregroundColor: AppColors.primarySageDark,
                  icon: Icons.payments_outlined,
                ),
              ],
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.surfaceCreamLight,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: SaasStyle.border),
                ),
                child: Column(
                  children: [
                    for (int idx = 0; idx < sale.items.length; idx++) ...[
                      if (idx > 0)
                        const Divider(color: SaasStyle.border, height: 14),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${sale.items[idx].quantity} × ${sale.items[idx].name}'
                                  '${(sale.items[idx].selectedSize != null && sale.items[idx].selectedSize!.trim().isNotEmpty) ? ' (Size ${sale.items[idx].selectedSize!.trim()})' : ''}',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textCharcoal,
                                  ),
                                ),
                                if (sale.items[idx].details.isNotEmpty)
                                  Text(
                                    sale.items[idx].details,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            rs(sale.items[idx].lineTotal),
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textCharcoal,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),
              _receiptRow('Subtotal', rs(sale.subtotal)),
              if (sale.discountPercent > 0)
                _receiptRow(
                  'Discount (${sale.discountPercent.toStringAsFixed(sale.discountPercent % 1 == 0 ? 0 : 1)}%)',
                  '- ${rs(sale.discountAmount)}',
                  color: AppColors.secondaryPink,
                ),
              const Divider(color: SaasStyle.border, height: 16),
              _receiptRow('Total', rs(sale.total),
                  bold: true, color: AppColors.successGreen),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close',
                style: TextStyle(color: AppColors.textMuted)),
          ),
          if (justCompleted)
            ElevatedButton.icon(
              onPressed: () => Navigator.pop(ctx),
              icon: const Icon(Icons.add_shopping_cart_rounded, size: 18),
              label: const Text('New sale'),
            ),
        ],
      ),
    );
  }

  Widget _stepper({
    required int qty,
    required VoidCallback onMinus,
    required VoidCallback onPlus,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceCreamLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: SaasStyle.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: 'Remove one',
            constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
            padding: const EdgeInsets.all(4),
            onPressed: onMinus,
            icon: const Icon(Icons.remove_rounded,
                size: 17, color: AppColors.textCharcoal),
          ),
          SizedBox(
            width: 24,
            child: Text(
              '$qty',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: AppColors.textCharcoal,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Add one',
            constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
            padding: const EdgeInsets.all(4),
            onPressed: onPlus,
            icon: const Icon(Icons.add_rounded,
                size: 17, color: AppColors.primarySage),
          ),
        ],
      ),
    );
  }

  Widget _buildCartLineRow(
    ({String key, Product product, String? size, int quantity}) line, {
    VoidCallback? onMutated,
  }) {
    final sizeLabel = (line.size != null && line.size!.trim().isNotEmpty)
        ? 'Size ${line.size!.trim()}'
        : null;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          _ProductThumbnail(product: line.product, size: 38),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  sizeLabel != null
                      ? '${line.product.name} · $sizeLabel'
                      : line.product.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textCharcoal,
                  ),
                ),
                Text(
                  '${rs(line.product.price)} × ${line.quantity} = ${rs(line.product.price * line.quantity)}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          _stepper(
            qty: line.quantity,
            onMinus: () {
              _decrease(line.product, size: line.size);
              onMutated?.call();
            },
            onPlus: () {
              _add(line.product, size: line.size);
              onMutated?.call();
            },
          ),
          IconButton(
            tooltip: 'Remove from sale',
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
            padding: EdgeInsets.zero,
            onPressed: () {
              setState(() => _cart.remove(line.key));
              onMutated?.call();
            },
            icon: const Icon(Icons.delete_outline_rounded,
                size: 18, color: AppColors.errorRed),
          ),
        ],
      ),
    );
  }

  void _openCart() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        side: BorderSide(color: SaasStyle.border),
      ),
      builder: (sheetCtx) => StatefulBuilder(
        builder: (sheetCtx, setSheet) {
          final lines = _lines;
          if (lines.isEmpty) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (Navigator.of(sheetCtx).canPop()) {
                Navigator.of(sheetCtx).pop();
              }
            });
          }
          return SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                16,
                20,
                MediaQuery.viewInsetsOf(sheetCtx).bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: SaasStyle.border,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Order Summary',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textCharcoal,
                          ),
                        ),
                        SaasStatusBadge(
                          label: '$_unitCount ${_unitCount == 1 ? 'item' : 'items'}',
                          backgroundColor: AppColors.primarySageTint,
                          foregroundColor: AppColors.primarySageDark,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    for (final l in lines)
                      _buildCartLineRow(l, onMutated: () => setSheet(() {})),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _discountController,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Discount (%) - optional',
                        hintText: '0',
                        prefixIcon: Icon(Icons.percent_rounded, size: 18),
                      ),
                      onChanged: (v) {
                        final d = double.tryParse(v.trim()) ?? 0;
                        final c = d < 0 ? 0.0 : (d > 100 ? 100.0 : d);
                        setState(() => _discount = c);
                        setSheet(() {});
                      },
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceCreamLight,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: SaasStyle.border),
                      ),
                      child: Column(
                        children: [
                          _receiptRow('Subtotal', rs(_subtotal)),
                          if (_discount > 0)
                            _receiptRow(
                              'Discount',
                              '- ${rs(_discountAmount)}',
                              color: AppColors.secondaryPink,
                            ),
                          const Divider(color: SaasStyle.border, height: 14),
                          _receiptRow('Total', rs(_total),
                              bold: true, color: AppColors.successGreen),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        TextButton(
                          onPressed: () {
                            _clearCart();
                            Navigator.pop(sheetCtx);
                          },
                          child: const Text('Clear',
                              style: TextStyle(color: AppColors.errorRed)),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: lines.isEmpty
                                ? null
                                : () {
                                    Navigator.pop(sheetCtx);
                                    _confirm();
                                  },
                            icon: const Icon(Icons.check_rounded, size: 20),
                            label: const Text('Confirm sale'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _filterChip(String label, bool selected, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 38),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: selected
                ? AppColors.primarySage
                : AppColors.surfaceCreamLight,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected ? AppColors.primarySage : SaasStyle.border,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? AppColors.onAccent : AppColors.textCharcoal,
            ),
          ),
        ),
      ),
    );
  }

  Widget _productTile(Product p) {
    final inCart = _qtyInCartForProduct(p.id);
    final out = p.isOutOfStock;
    Color stockColor = AppColors.successGreen;
    Color stockBg = AppColors.successGreenLight;
    String stockText = '${p.quantity} in stock';
    if (out) {
      stockColor = AppColors.errorRed;
      stockBg = AppColors.errorRedLight;
      stockText = 'Out of stock';
    } else if (p.isLowStock) {
      stockColor = AppColors.warningAmber;
      stockBg = AppColors.warningAmberLight;
      stockText = p.hasSizeVariants
          ? 'Low sizes (${p.quantity} total)'
          : 'Only ${p.quantity} left';
    }

    Widget trailing;
    if (out) {
      trailing = const SaasStatusBadge(
        label: 'Sold out',
        backgroundColor: AppColors.errorRedLight,
        foregroundColor: AppColors.errorRed,
      );
    } else if (p.hasSizeVariants) {
      trailing = OutlinedButton.icon(
        onPressed: () => _pickSizeToAdd(p),
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 40),
          padding: const EdgeInsets.symmetric(horizontal: 12),
        ),
        icon: const Icon(Icons.straighten_rounded, size: 17),
        label: Text(inCart > 0 ? 'Size ($inCart)' : 'Size'),
      );
    } else if (inCart == 0) {
      trailing = OutlinedButton.icon(
        onPressed: () => _add(p),
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 40),
          padding: const EdgeInsets.symmetric(horizontal: 12),
        ),
        icon: const Icon(Icons.add_rounded, size: 18),
        label: const Text('Add'),
      );
    } else {
      trailing = _stepper(
        qty: inCart,
        onMinus: () => _decrease(p),
        onPlus: () => _add(p),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: SaasCard(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
        color: inCart > 0 ? AppColors.primarySageTint : AppColors.surfaceWhite,
        borderColor: inCart > 0 ? AppColors.primarySage : SaasStyle.border,
        onTap: out ? null : () => _add(p),
        child: Opacity(
          opacity: out ? 0.55 : 1,
          child: Row(
            children: [
              _ProductThumbnail(product: p, size: 44),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      p.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textCharcoal,
                      ),
                    ),
                    if (p.detailsLine.isNotEmpty)
                      Text(
                        p.detailsLine,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.textMuted,
                        ),
                      ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          rs(p.price),
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textCharcoal,
                          ),
                        ),
                        SaasStatusBadge(
                          label: stockText,
                          backgroundColor: stockBg,
                          foregroundColor: stockColor,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              trailing,
            ],
          ),
        ),
      ),
    );
  }

  Widget _historyTile(Sale sale) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: SaasCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        onTap: () => _showReceipt(sale),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: AppColors.successGreenLight,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.receipt_long_rounded,
                  color: AppColors.successGreen, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Sale #${sale.number}',
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textCharcoal,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${sale.itemCount} ${sale.itemCount == 1 ? 'item' : 'items'} · ${fmtDateTime(sale.date)}'
                    '${(sale.paymentMethod != null && sale.paymentMethod!.trim().isNotEmpty) ? ' · ${sale.paymentMethod!.trim()}' : ''}',
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '+${rs(sale.total)}',
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.successGreen,
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  'Tap for receipt',
                  style: TextStyle(
                    fontSize: 10.5,
                    color: AppColors.textSubtle,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDesktopCartPanel() {
    final lines = _lines;
    return SaasCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(Icons.shopping_cart_checkout_rounded,
                      size: 20, color: AppColors.primarySage),
                  SizedBox(width: 8),
                  Text(
                    'Current Order',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textCharcoal,
                    ),
                  ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SaasStatusBadge(
                    label: '$_unitCount ${_unitCount == 1 ? 'item' : 'items'}',
                    backgroundColor: AppColors.primarySageTint,
                    foregroundColor: AppColors.primarySageDark,
                  ),
                  if (lines.isNotEmpty) ...[
                    const SizedBox(width: 6),
                    TextButton(
                      onPressed: _clearCart,
                      child: const Text(
                        'Clear',
                        style: TextStyle(
                          color: AppColors.errorRed,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
          const Divider(color: SaasStyle.border, height: 22),
          if (lines.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 28),
              child: Center(
                child: Column(
                  children: [
                    Icon(Icons.add_shopping_cart_rounded,
                        size: 36, color: AppColors.textSubtle),
                    SizedBox(height: 10),
                    Text(
                      'Cart is empty',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textCharcoal,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Select products on the left to build this sale.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else ...[
            for (final l in lines) _buildCartLineRow(l),
            const SizedBox(height: 12),
            TextField(
              controller: _discountController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Discount (%) - optional',
                hintText: '0',
                prefixIcon: Icon(Icons.percent_rounded, size: 18),
              ),
              onChanged: (v) {
                final d = double.tryParse(v.trim()) ?? 0;
                final c = d < 0 ? 0.0 : (d > 100 ? 100.0 : d);
                setState(() => _discount = c);
              },
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surfaceCreamLight,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: SaasStyle.border),
              ),
              child: Column(
                children: [
                  _receiptRow('Subtotal', rs(_subtotal)),
                  if (_discount > 0)
                    _receiptRow(
                      'Discount',
                      '- ${rs(_discountAmount)}',
                      color: AppColors.secondaryPink,
                    ),
                  const Divider(color: SaasStyle.border, height: 14),
                  _receiptRow('Total', rs(_total),
                      bold: true, color: AppColors.successGreen),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _confirm,
                icon: const Icon(Icons.check_rounded, size: 20),
                label: const Text('Confirm sale'),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildModeToggle() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: AppColors.surfaceCreamLight,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: SaasStyle.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _modePill(
              label: 'POS Checkout',
              icon: Icons.point_of_sale_rounded,
              selected: !_showHistory,
              onTap: () => setState(() => _showHistory = false),
            ),
            _modePill(
              label: 'History (${widget.sales.length})',
              icon: Icons.receipt_long_rounded,
              selected: _showHistory,
              onTap: () => setState(() => _showHistory = true),
            ),
          ],
        ),
      ),
    );
  }

  Widget _modePill({
    required String label,
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.primarySage : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 16,
              color: selected ? AppColors.onAccent : AppColors.textMuted,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? AppColors.onAccent : AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSalesMenuButton() {
    final hasDemo = DemoDataService.hasDemoData(widget.products, widget.sales);
    return PopupMenuButton<String>(
      tooltip: 'Sales & demo options',
      color: AppColors.surfaceCreamLight,
      icon: const Icon(Icons.more_vert_rounded, color: AppColors.textMuted),
      onSelected: (v) {
        if (v == 'load_demo') {
          (widget.onLoadDemoData ?? widget.onLoadSamples)();
        } else if (v == 'remove_demo') {
          widget.onRemoveDemoData?.call();
        } else if (v == 'load') {
          widget.onLoadSamples();
        } else if (v == 'clear') {
          _confirmClear();
        }
      },
      itemBuilder: (ctx) => [
        const PopupMenuItem(
          value: 'load_demo',
          child: Row(children: [
            Icon(Icons.auto_awesome_rounded,
                size: 18, color: AppColors.primarySage),
            SizedBox(width: 10),
            Text('Load Sample Products'),
          ]),
        ),
        if (widget.onRemoveDemoData != null)
          PopupMenuItem(
            value: 'remove_demo',
            enabled: hasDemo,
            child: Row(children: [
              Icon(
                Icons.delete_outline_rounded,
                size: 18,
                color: hasDemo ? AppColors.errorRed : AppColors.textSubtle,
              ),
              const SizedBox(width: 10),
              Text(
                'Remove Sample Data',
                style: TextStyle(
                  color: hasDemo ? AppColors.textCharcoal : AppColors.textSubtle,
                ),
              ),
            ]),
          ),
        const PopupMenuDivider(),
        const PopupMenuItem(
          value: 'load',
          child: Row(children: [
            Icon(Icons.receipt_long_outlined,
                size: 18, color: AppColors.textMuted),
            SizedBox(width: 10),
            Text('Load sample sales only'),
          ]),
        ),
        const PopupMenuItem(
          value: 'clear',
          child: Row(children: [
            Icon(Icons.delete_sweep_outlined,
                size: 18, color: AppColors.errorRed),
            SizedBox(width: 10),
            Text('Clear sales history'),
          ]),
        ),
      ],
    );
  }

  Widget _buildHistorySection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SaasSectionHeader(
          title: 'Sales History',
          subtitle: '${widget.sales.length} recorded transactions',
          trailing: _buildSalesMenuButton(),
        ),
        const SizedBox(height: 12),
        if (widget.sales.isEmpty)
          SaasEmptyState(
            icon: Icons.receipt_long_outlined,
            title: 'No sales yet',
            message: 'Confirmed sales and receipts will appear here.',
            action: OutlinedButton.icon(
              onPressed: widget.onLoadDemoData ?? widget.onLoadSamples,
              icon: const Icon(Icons.auto_awesome_rounded, size: 18),
              label: const Text('Load Sample Products'),
            ),
          )
        else ...[
          for (final sale in widget.sales.take(30)) _historyTile(sale),
          if (widget.sales.length > 30)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'Showing the latest 30 of ${widget.sales.length} sales.',
                style: const TextStyle(
                    fontSize: 12, color: AppColors.textMuted),
              ),
            ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final q = _query.toLowerCase();
    final products = widget.products.where((p) {
      if (_category != 'All' && p.category != _category) return false;
      if (q.isEmpty) return true;
      return p.name.toLowerCase().contains(q) ||
          p.brand.toLowerCase().contains(q) ||
          (p.flavor ?? '').toLowerCase().contains(q) ||
          (p.barcode ?? '').toLowerCase().contains(q) ||
          p.category.toLowerCase().contains(q);
    }).toList()
      ..sort((a, b) {
        if (a.isOutOfStock != b.isOutOfStock) return a.isOutOfStock ? 1 : -1;
        return a.name.toLowerCase().compareTo(b.name.toLowerCase());
      });

    final now = DateTime.now();
    final today = widget.sales.where((s) =>
        s.date.year == now.year &&
        s.date.month == now.month &&
        s.date.day == now.day);
    final todayRevenue = today.fold<double>(0, (sum, s) => sum + s.total);
    final todayCount = today.length;
    final avgSale = todayCount == 0 ? 0.0 : todayRevenue / todayCount;

    final width = MediaQuery.sizeOf(context).width;
    final isSplitPos = width >= 940;
    final isWideHeader = width >= 660;

    final catalogSection = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Today summary KPIs
        SaasCard(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
          color: AppColors.surfaceCreamLight,
          child: Row(
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: _SummaryStat(
                        label: "Today's Revenue", value: rs(todayRevenue)),
                  ),
                ),
              ),
              Container(width: 1, height: 28, color: SaasStyle.border),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: _SummaryStat(label: 'Sales', value: '$todayCount'),
                  ),
                ),
              ),
              Container(width: 1, height: 28, color: SaasStyle.border),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: _SummaryStat(
                        label: 'Avg. Sale', value: rs(avgSale, decimals: 0)),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Search & Category filter toolbar
        SaasCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _searchController,
                onChanged: (v) => setState(() => _query = v.trim()),
                decoration: InputDecoration(
                  hintText: 'Search name, brand, flavor or barcode...',
                  prefixIcon: const Icon(Icons.search_rounded,
                      color: AppColors.textMuted),
                  suffixIcon: _query.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear_rounded,
                              color: AppColors.textMuted),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _query = '');
                          },
                        )
                      : null,
                ),
              ),
              const SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _filterChip('All', _category == 'All',
                        () => setState(() => _category = 'All')),
                    for (final c in widget.categories)
                      _filterChip(c, _category == c,
                          () => setState(() => _category = c)),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        if (widget.products.isEmpty)
          SaasEmptyState(
            icon: Icons.inventory_2_outlined,
            title: 'No products to sell yet',
            message:
                'Add products in Inventory or load a sample demo dataset tailored for ${widget.shopName}.',
            action: OutlinedButton.icon(
              onPressed: widget.onLoadDemoData ?? widget.onLoadSamples,
              icon: const Icon(Icons.auto_awesome_rounded, size: 18),
              label: const Text('Load Sample Products'),
            ),
          )
        else if (products.isEmpty)
          const SaasEmptyState(
            icon: Icons.search_off_rounded,
            title: 'No matching products',
            message: 'Try another keyword, barcode, or category.',
          )
        else
          for (final p in products) _productTile(p),
      ],
    );

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              width >= 900 ? 24 : 16,
              18,
              width >= 900 ? 24 : 16,
              24,
            ),
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1240),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SaasPageHeader(
                        title: _showHistory ? 'Sales History' : 'Sales & POS',
                        subtitle: _showHistory
                            ? 'Review completed receipts and transaction history.'
                            : 'Search products by name or barcode, adjust quantities, and checkout.',
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (isWideHeader) _buildModeToggle(),
                            if (!_showHistory) _buildSalesMenuButton(),
                          ],
                        ),
                      ),
                      if (!isWideHeader) ...[
                        const SizedBox(height: 12),
                        _buildModeToggle(),
                      ],
                      const SizedBox(height: 18),
                      if (_showHistory)
                        _buildHistorySection()
                      else if (isSplitPos)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(flex: 7, child: catalogSection),
                            const SizedBox(width: 18),
                            Expanded(
                              flex: 5,
                              child: _buildDesktopCartPanel(),
                            ),
                          ],
                        )
                      else
                        catalogSection,
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),

        // Sticky cart bar for mobile / narrow tablet
        if (!isSplitPos && !_showHistory)
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
            alignment: Alignment.bottomCenter,
            child: (_cart.isNotEmpty && _lines.isNotEmpty)
                ? Container(
                    margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                    padding: const EdgeInsets.fromLTRB(14, 8, 10, 8),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceWhite,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.primarySage),
                      boxShadow: SaasStyle.cardShadow,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: _openCart,
                            child: Container(
                              constraints: const BoxConstraints(minHeight: 48),
                              alignment: Alignment.centerLeft,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        '$_unitCount ${_unitCount == 1 ? 'item' : 'items'} · tap to review',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: AppColors.textMuted,
                                        ),
                                      ),
                                      const Icon(Icons.expand_less_rounded,
                                          size: 16,
                                          color: AppColors.textMuted),
                                    ],
                                  ),
                                  Text(
                                    rs(_total),
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textCharcoal,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton.icon(
                          onPressed: _confirm,
                          icon: const Icon(Icons.check_rounded, size: 20),
                          label: const Text('Confirm sale'),
                        ),
                      ],
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),
      ],
    );
  }
}

class _SummaryStat extends StatelessWidget {
  final String label;
  final String value;

  const _SummaryStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: AppColors.textMuted,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: AppColors.textCharcoal,
          ),
        ),
      ],
    );
  }
}

// ============================================================================
// 4. REPORTS VIEW (TAB 3)
// ============================================================================

/// Reports: revenue, profit, daily chart, categories, top products, stock.
class ReportsView extends StatefulWidget {
  final List<Product> products;
  final List<Sale> sales;

  const ReportsView({
    super.key,
    this.products = const [],
    this.sales = const [],
  });

  @override
  State<ReportsView> createState() => _ReportsViewState();
}

class _ReportsViewState extends State<ReportsView> {
  int _rangeDays = 7; // 1 = today, 7, 30

  static const List<Color> _palette = [
    AppColors.primarySage,
    AppColors.secondaryPink,
    AppColors.warningAmber,
    AppColors.successGreen,
    AppColors.primarySageDark,
    AppColors.errorRed,
  ];

  Widget _rangeChip(String label, int days) {
    final selected = _rangeDays == days;
    return InkWell(
      borderRadius: BorderRadius.circular(11),
      onTap: () => setState(() => _rangeDays = days),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        constraints: const BoxConstraints(minHeight: 38),
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: selected ? AppColors.primarySage : Colors.transparent,
          borderRadius: BorderRadius.circular(11),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? AppColors.onAccent : AppColors.textMuted,
          ),
        ),
      ),
    );
  }

  Widget _emptyNote(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.primarySageTint,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.insights_outlined,
                size: 18, color: AppColors.primarySage),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRevenueChartCard({
    required DateTime now,
    required int chartDays,
    required List<double> daily,
    required double peak,
    required List<String> weekdayLetters,
  }) {
    return SaasCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SaasSectionHeader(
            title: 'Revenue Trend',
            subtitle: 'Daily sales across the last $chartDays days',
            trailing: peak > 0
                ? SaasStatusBadge(
                    label: 'Best: ${rs(peak)}',
                    backgroundColor: AppColors.primarySageTint,
                    foregroundColor: AppColors.primarySageDark,
                  )
                : null,
          ),
          const SizedBox(height: 14),
          if (peak == 0)
            _emptyNote(
              'No sales in this period yet. Confirmed sales will show up here.',
            )
          else ...[
            SizedBox(
              height: 150,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (var i = 0; i < daily.length; i++)
                    Expanded(
                      child: Tooltip(
                        message:
                            '${fmtDate(DateTime(now.year, now.month, now.day - (daily.length - 1 - i)))}: ${rs(daily[i])}',
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: chartDays > 10 ? 1.5 : 5,
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Container(
                                height: daily[i] == 0
                                    ? 4
                                    : 10 + 132 * (daily[i] / peak),
                                decoration: BoxDecoration(
                                  gradient: daily[i] == 0
                                      ? null
                                      : LinearGradient(
                                          begin: Alignment.bottomCenter,
                                          end: Alignment.topCenter,
                                          colors: i == daily.length - 1
                                              ? [
                                                  AppColors.secondaryPink
                                                      .withAlpha(180),
                                                  AppColors.secondaryPink,
                                                ]
                                              : [
                                                  AppColors.primarySage
                                                      .withAlpha(165),
                                                  AppColors.primarySage,
                                                ],
                                        ),
                                  color: daily[i] == 0
                                      ? SaasStyle.border
                                      : null,
                                  borderRadius: BorderRadius.circular(5),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const Divider(color: SaasStyle.border, height: 14),
            if (chartDays <= 10)
              Row(
                children: [
                  for (var i = 0; i < daily.length; i++)
                    Expanded(
                      child: Center(
                        child: Text(
                          weekdayLetters[DateTime(
                                now.year,
                                now.month,
                                now.day - (daily.length - 1 - i),
                              ).weekday -
                              1],
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: i == daily.length - 1
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: i == daily.length - 1
                                ? AppColors.textCharcoal
                                : AppColors.textMuted,
                          ),
                        ),
                      ),
                    ),
                ],
              )
            else
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    fmtDate(DateTime(
                        now.year, now.month, now.day - (chartDays - 1))),
                    style: const TextStyle(
                        fontSize: 11, color: AppColors.textMuted),
                  ),
                  const Text(
                    'Today',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textCharcoal,
                    ),
                  ),
                ],
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildCategorySalesCard({
    required String rangeLabel,
    required List<MapEntry<String, double>> categories,
    required double categoryTotal,
  }) {
    return SaasCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SaasSectionHeader(title: 'Sales by Category', subtitle: rangeLabel),
          const SizedBox(height: 14),
          if (categories.isEmpty)
            _emptyNote('No sales in this period yet.')
          else
            for (var i = 0; i < categories.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            categories[i].key,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textCharcoal,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${rs(categories[i].value)} · ${categoryTotal > 0 ? (categories[i].value / categoryTotal * 100).round() : 0}%',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: categoryTotal > 0
                            ? categories[i].value / categoryTotal
                            : 0,
                        minHeight: 8,
                        backgroundColor: AppColors.surfaceCreamLight,
                        color: _palette[i % _palette.length],
                      ),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }

  Widget _buildTopProductsCard({
    required String rangeLabel,
    required List<TopProduct> top,
  }) {
    return SaasCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SaasSectionHeader(title: 'Top 5 Products', subtitle: rangeLabel),
          const SizedBox(height: 14),
          if (top.isEmpty)
            _emptyNote('No sales in this period yet.')
          else
            for (var i = 0; i < top.length; i++)
              Padding(
                padding: EdgeInsets.only(bottom: i == top.length - 1 ? 0 : 12),
                child: Row(
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: i == 0
                            ? AppColors.primarySage
                            : AppColors.surfaceCreamLight,
                        borderRadius: BorderRadius.circular(9),
                        border: Border.all(
                          color: i == 0
                              ? AppColors.primarySage
                              : SaasStyle.border,
                        ),
                      ),
                      child: Text(
                        '${i + 1}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: i == 0
                              ? AppColors.onAccent
                              : AppColors.textCharcoal,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            top[i].name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textCharcoal,
                            ),
                          ),
                          if (top[i].details.isNotEmpty)
                            Text(
                              top[i].details,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.textMuted,
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '${top[i].units} sold',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textCharcoal,
                          ),
                        ),
                        Text(
                          rs(top[i].revenue),
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }

  Widget _buildStockReportCard({
    required double stockTotal,
    required List<MapEntry<String, double>> stockEntries,
    required List<Product> attention,
  }) {
    return SaasCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SaasSectionHeader(
            title: 'Inventory Valuation',
            subtitle: 'Stock value at selling price',
            trailing: SaasStatusBadge(
              label: '${widget.products.length} SKUs',
              backgroundColor: AppColors.surfaceCreamLight,
              foregroundColor: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            rs(stockTotal),
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5,
              color: AppColors.textCharcoal,
            ),
          ),
          const SizedBox(height: 14),
          if (stockEntries.isEmpty)
            _emptyNote('Add products in Inventory to track stock valuation.')
          else
            for (final e in stockEntries)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        e.key,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                    Text(
                      rs(e.value),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textCharcoal,
                      ),
                    ),
                  ],
                ),
              ),
          const Divider(color: SaasStyle.border, height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  attention.isEmpty
                      ? 'Stock Health'
                      : '${attention.length} ${attention.length == 1 ? 'Product Needs' : 'Products Need'} Attention',
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textCharcoal,
                  ),
                ),
              ),
              if (attention.isEmpty) ...[
                const SizedBox(width: 8),
                const SaasStatusBadge(
                  label: 'All healthy',
                  backgroundColor: AppColors.successGreenLight,
                  foregroundColor: AppColors.successGreen,
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          if (attention.isEmpty)
            const Text(
              'No low-stock, out-of-stock, or expiring items right now.',
              style: TextStyle(fontSize: 12.5, color: AppColors.textMuted),
            )
          else
            for (final p in attention.take(5))
              Padding(
                padding: const EdgeInsets.only(bottom: 7),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        p.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      alertReasonText(p),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: alertReasonColor(p),
                      ),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final from = DateTime(now.year, now.month, now.day - (_rangeDays - 1));
    final inRange =
        widget.sales.where((s) => !s.date.isBefore(from)).toList();

    final revenue = inRange.fold<double>(0, (sum, s) => sum + s.total);
    final itemsSold = inRange.fold<int>(0, (sum, s) => sum + s.itemCount);
    final count = inRange.length;
    final avg = count == 0 ? 0.0 : revenue / count;

    // Profit only from sales where every item has a purchase price.
    double profit = 0;
    int profitSales = 0;
    for (final s in inRange) {
      if (s.items.every((i) => i.unitCost != null)) {
        final cost = s.items
            .fold<double>(0, (sum, i) => sum + i.unitCost! * i.quantity);
        profit += s.total - cost;
        profitSales++;
      }
    }
    String profitValue;
    String? profitNote;
    if (profitSales == 0) {
      profitValue = count == 0 ? rs(0) : 'Not available';
      profitNote = count == 0 ? 'No cost data' : 'Add purchase prices';
    } else {
      profitValue = rs(profit);
      profitNote = profitSales < count
          ? 'From $profitSales of $count sales'
          : 'Estimated gross margin';
    }

    // Chart data
    final chartDays = _rangeDays == 1 ? 7 : _rangeDays;
    final daily = dailyRevenue(widget.sales, chartDays);
    final peak = daily.fold<double>(0, (m, v) => v > m ? v : m);
    const weekdayLetters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

    // Category totals
    final byCategory = <String, double>{};
    for (final s in inRange) {
      for (final i in s.items) {
        var cat = i.category;
        if (cat.isEmpty) {
          cat = 'Other';
          for (final p in widget.products) {
            if (p.id == i.productId) {
              cat = p.category;
              break;
            }
          }
        }
        byCategory[cat] = (byCategory[cat] ?? 0) + i.lineTotal;
      }
    }
    final categories = byCategory.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final categoryTotal =
        categories.fold<double>(0, (sum, e) => sum + e.value);

    final top = topProducts(inRange, limit: 5);

    // Stock report
    final stockByCategory = <String, double>{};
    for (final p in widget.products) {
      stockByCategory[p.category] =
          (stockByCategory[p.category] ?? 0) + p.price * p.quantity;
    }
    final stockEntries = stockByCategory.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final stockTotal =
        stockEntries.fold<double>(0, (sum, e) => sum + e.value);
    final attention = widget.products.where((p) => p.needsAttention).toList()
      ..sort((a, b) => alertRank(a).compareTo(alertRank(b)));

    final rangeLabel = _rangeDays == 1 ? 'Today' : 'Last $_rangeDays days';

    final width = MediaQuery.sizeOf(context).width;
    final isWideHeader = width >= 660;
    final isTwoColumn = width >= 920;
    final kpiColumns = width >= 780 ? 4 : 2;

    final rangePicker = Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surfaceCreamLight,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: SaasStyle.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _rangeChip('Today', 1),
          _rangeChip('7 days', 7),
          _rangeChip('30 days', 30),
        ],
      ),
    );

    final revenueChart = _buildRevenueChartCard(
      now: now,
      chartDays: chartDays,
      daily: daily,
      peak: peak,
      weekdayLetters: weekdayLetters,
    );
    final categoryCard = _buildCategorySalesCard(
      rangeLabel: rangeLabel,
      categories: categories,
      categoryTotal: categoryTotal,
    );
    final topCard = _buildTopProductsCard(rangeLabel: rangeLabel, top: top);
    final stockCard = _buildStockReportCard(
      stockTotal: stockTotal,
      stockEntries: stockEntries,
      attention: attention,
    );

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        width >= 900 ? 24 : 16,
        18,
        width >= 900 ? 24 : 16,
        28,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1240),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SaasPageHeader(
                title: 'Reports & Analytics',
                subtitle:
                    'Revenue, profit margins, top sellers, and stock valuation.',
                trailing: isWideHeader ? rangePicker : null,
              ),
              if (!isWideHeader) ...[
                const SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: rangePicker,
                ),
              ],
              const SizedBox(height: 18),

              // Summary KPI Grid (overflow-safe)
              GridView(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: kpiColumns,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  mainAxisExtent: 128,
                ),
                children: [
                  SaasKpiCard(
                    title: 'Revenue',
                    value: rs(revenue),
                    subtitle: rangeLabel,
                    icon: Icons.payments_outlined,
                    accentColor: AppColors.successGreen,
                    badgeBg: AppColors.successGreenLight,
                    badgeTextColor: AppColors.successGreen,
                  ),
                  SaasKpiCard(
                    title: 'Profit',
                    value: profitValue,
                    subtitle: profitNote,
                    icon: Icons.trending_up_rounded,
                    accentColor: AppColors.primarySage,
                    badgeBg: AppColors.primarySageTint,
                    badgeTextColor: AppColors.primarySageDark,
                  ),
                  SaasKpiCard(
                    title: 'Items sold',
                    value: '$itemsSold',
                    subtitle: rangeLabel,
                    icon: Icons.shopping_bag_outlined,
                    accentColor: AppColors.secondaryPink,
                    badgeBg: AppColors.secondaryPink.withAlpha(32),
                    badgeTextColor: AppColors.secondaryPink,
                  ),
                  SaasKpiCard(
                    title: 'Sales',
                    value: '$count',
                    subtitle: 'Avg. ${rs(avg, decimals: 0)}',
                    icon: Icons.receipt_long_outlined,
                    accentColor: AppColors.warningAmber,
                    badgeBg: AppColors.warningAmberLight,
                    badgeTextColor: AppColors.warningAmber,
                  ),
                ],
              ),
              const SizedBox(height: 18),

              if (isTwoColumn) ...[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 7, child: revenueChart),
                    const SizedBox(width: 16),
                    Expanded(flex: 5, child: categoryCard),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 6, child: topCard),
                    const SizedBox(width: 16),
                    Expanded(flex: 6, child: stockCard),
                  ],
                ),
              ] else ...[
                revenueChart,
                const SizedBox(height: 14),
                categoryCard,
                const SizedBox(height: 14),
                topCard,
                const SizedBox(height: 14),
                stockCard,
              ],
            ],
          ),
        ),
      ),
    );
  }
}