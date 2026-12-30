import 'dart:math' as math;

import '../main.dart';

/// Supported demo catalog profiles matched to a business's Firestore settings.
enum DemoBusinessKind {
  supplements('Supplements & Fitness'),
  clothing('Clothing & Apparel'),
  grocery('Grocery & Mart'),
  electronics('Electronics & Tech'),
  pharmacy('Pharmacy & Health'),
  general('General Retail');

  final String label;
  const DemoBusinessKind(this.label);
}

/// Deterministic one-click demo dataset generator for StockPilot.
///
/// Generates products matching the currently logged-in business's
/// `businessType`, `categories`, and `shopName` from Firestore.
/// Every generated record uses a recognizable ID prefix so the generator can:
///  - prevent duplicate inserts when clicked repeatedly,
///  - remove ONLY demo records without touching real business data.
class DemoDataService {
  static const String productIdPrefix = 'demo_sp_prod_';
  static const String saleIdPrefix = 'demo_sp_sale_';

  static const List<String> paymentMethods = [
    'Cash',
    'Card',
    'Bank Transfer',
    'Easypaisa',
    'JazzCash',
  ];

  static bool isDemoProductId(String id) => id.startsWith(productIdPrefix);
  static bool isDemoSaleId(String id) => id.startsWith(saleIdPrefix);

  static bool hasDemoData(List<Product> products, List<Sale> sales) {
    return products.any((p) => isDemoProductId(p.id)) ||
        sales.any((s) => isDemoSaleId(s.id));
  }

  /// Resolves the best matching [DemoBusinessKind] strictly from the
  /// signed-in business's Firestore profile (`businessType`, `categories`, `shopName`).
  static DemoBusinessKind resolveBusinessKind({
    String? businessType,
    String? shopName,
    List<String> categories = const [],
  }) {
    DemoBusinessKind? matchText(String text) {
      final t = text.toLowerCase().trim();
      if (t.isEmpty) return null;

      if (t.contains('cloth') ||
          t.contains('apparel') ||
          t.contains('fashion') ||
          t.contains('garment') ||
          t.contains('boutique') ||
          t.contains('wear') ||
          t.contains('shirt') ||
          t.contains('tops') ||
          t.contains('bottoms') ||
          t.contains('footwear') ||
          t.contains('outerwear')) {
        return DemoBusinessKind.clothing;
      }
      if (t.contains('supplement') ||
          t.contains('fitness') ||
          t.contains('gym') ||
          t.contains('nutrojenix') ||
          t.contains('nutrition') ||
          t.contains('protein') ||
          t.contains('creatine') ||
          t.contains('pre-workout')) {
        return DemoBusinessKind.supplements;
      }
      if (t.contains('grocery') ||
          t.contains('mart') ||
          t.contains('supermarket') ||
          t.contains('kirayana') ||
          t.contains('bakery') ||
          t.contains('beverages') ||
          t.contains('snacks') ||
          t.contains('grains')) {
        return DemoBusinessKind.grocery;
      }
      if (t.contains('electronic') ||
          t.contains('tech') ||
          t.contains('mobile') ||
          t.contains('phone') ||
          t.contains('gadget') ||
          t.contains('computer') ||
          t.contains('charger') ||
          t.contains('audio')) {
        return DemoBusinessKind.electronics;
      }
      if (t.contains('pharmacy') ||
          t.contains('medical') ||
          t.contains('medicine') ||
          t.contains('clinic') ||
          t.contains('chemist') ||
          t.contains('first aid') ||
          t.contains('health')) {
        return DemoBusinessKind.pharmacy;
      }
      if (t.contains('general retail') || t.contains('retail')) {
        return DemoBusinessKind.general;
      }
      return null;
    }

    // 1) Explicit businessType from users/{uid}.businessType
    final fromType = matchText(businessType ?? '');
    if (fromType != null) return fromType;

    // 2) Categories configured on users/{uid}.categories
    if (categories.isNotEmpty) {
      final fromCategories = matchText(categories.join(' '));
      if (fromCategories != null) return fromCategories;
    }

    // 3) Business / shop name from users/{uid}.shopName
    final fromName = matchText(shopName ?? '');
    if (fromName != null) return fromName;

    // 4) Safe neutral fallback (never defaults a non-supplement shop to NutroJenix)
    return DemoBusinessKind.general;
  }

  /// Generates 16–18 realistic sample products tailored to the active business.
  static List<Product> buildSampleProducts({
    String? businessType,
    String? shopName,
    List<String> categories = const [],
    DemoBusinessKind? kindOverride,
    DateTime? now,
  }) {
    final base = now ?? DateTime.now();
    DateTime inDays(int days) =>
        DateTime(base.year, base.month, base.day).add(Duration(days: days));

    final kind = kindOverride ??
        resolveBusinessKind(
          businessType: businessType,
          shopName: shopName,
          categories: categories,
        );

    final brandLabel = (shopName != null && shopName.trim().isNotEmpty)
        ? shopName.trim()
        : kind.label;

    switch (kind) {
      case DemoBusinessKind.supplements:
        return _buildSupplementsProducts(inDays);
      case DemoBusinessKind.clothing:
        return _buildClothingProducts(brandLabel);
      case DemoBusinessKind.grocery:
        return _buildGroceryProducts(inDays);
      case DemoBusinessKind.electronics:
        return _buildElectronicsProducts();
      case DemoBusinessKind.pharmacy:
        return _buildPharmacyProducts(inDays);
      case DemoBusinessKind.general:
        return _buildGeneralRetailProducts(brandLabel);
    }
  }

  static List<Product> _buildSupplementsProducts(DateTime Function(int) inDays) {
    return [
      Product(
        id: '${productIdPrefix}01',
        name: 'Gold Standard Whey Protein 2.27kg',
        brand: 'Optimum Nutrition',
        category: 'Protein',
        flavor: 'Double Rich Chocolate',
        size: '2.27kg',
        barcode: '8964010100011',
        description:
            '24g whey protein isolate & concentrate blend per scoop for lean muscle recovery.',
        price: 22500,
        purchasePrice: 18500,
        quantity: 16,
        minStockLevel: 5,
        expiryDate: inDays(320),
        batchNumber: 'ON-WP-2601',
      ),
      Product(
        id: '${productIdPrefix}02',
        name: 'ISO100 Hydrolyzed Whey 2.3kg',
        brand: 'Dymatize',
        category: 'Protein',
        flavor: 'Gourmet Vanilla',
        size: '2.3kg',
        barcode: '8964010100028',
        description:
            'Fast-digesting hydrolyzed whey protein isolate with 25g protein and 5.5g BCAAs.',
        price: 25800,
        purchasePrice: 21500,
        quantity: 3, // Low stock
        minStockLevel: 5,
        expiryDate: inDays(275),
        batchNumber: 'DY-ISO-2602',
      ),
      Product(
        id: '${productIdPrefix}03',
        name: 'Nitro-Tech Ripped Whey 1.8kg',
        brand: 'MuscleTech',
        category: 'Protein',
        flavor: 'French Vanilla',
        size: '1.8kg',
        barcode: '8964010100035',
        description:
            'High-protein formula with added L-Carnitine and CLA for lean definition.',
        price: 19200,
        purchasePrice: 15800,
        quantity: 9,
        minStockLevel: 4,
        expiryDate: inDays(22), // Expiring soon
        batchNumber: 'MT-NTR-2511',
      ),
      Product(
        id: '${productIdPrefix}04',
        name: 'Serious Mass Gainer 5.4kg',
        brand: 'Optimum Nutrition',
        category: 'Protein',
        flavor: 'Chocolate',
        size: '5.4kg',
        barcode: '8964010100042',
        description:
            '1,250 calories and 50g protein per serving for high-calorie weight gain.',
        price: 16900,
        purchasePrice: 13800,
        quantity: 8,
        minStockLevel: 4,
        expiryDate: inDays(45), // Expiring soon
        batchNumber: 'ON-SM-2512',
      ),
      Product(
        id: '${productIdPrefix}05',
        name: 'Carb-Free Protein Bars (Box of 12)',
        brand: 'Quest Nutrition',
        category: 'Protein',
        flavor: 'Cookies & Cream',
        size: '12 × 60g',
        barcode: '8964010100059',
        description:
            '21g protein and 1g sugar per bar for convenient post-workout snacking.',
        price: 8400,
        purchasePrice: 6600,
        quantity: 2, // Low stock
        minStockLevel: 5,
        expiryDate: inDays(18), // Expiring soon
        batchNumber: 'QN-BAR-2510',
      ),
      Product(
        id: '${productIdPrefix}06',
        name: 'Creatine Monohydrate 300g',
        brand: 'MyProtein',
        category: 'Creatine',
        flavor: 'Unflavored',
        size: '300g',
        barcode: '8964010100066',
        description:
            'Micronized 100% pure creatine monohydrate to support strength and power output.',
        price: 6200,
        purchasePrice: 4800,
        quantity: 0, // Out of stock
        minStockLevel: 6,
        expiryDate: inDays(410),
        batchNumber: 'MP-CR-2603',
      ),
      Product(
        id: '${productIdPrefix}07',
        name: 'Creatine Monohydrate 500g',
        brand: 'NutroJenix Labs',
        category: 'Creatine',
        flavor: 'Unflavored',
        size: '500g',
        barcode: '8964010100073',
        description:
            'Ultra-pure micronized creatine powder for improved high-intensity performance.',
        price: 8900,
        purchasePrice: 6900,
        quantity: 14,
        minStockLevel: 5,
        expiryDate: inDays(365),
        batchNumber: 'NJ-CR-2604',
      ),
      Product(
        id: '${productIdPrefix}08',
        name: 'C4 Original Pre-Workout 300g',
        brand: 'Cellucor',
        category: 'Pre-workout',
        flavor: 'Fruit Punch',
        size: '300g',
        barcode: '8964010100080',
        description:
            'Explosive energy and endurance pre-workout with CarnoSyn beta-alanine and caffeine.',
        price: 7800,
        purchasePrice: 6000,
        quantity: 4, // Low stock
        minStockLevel: 5,
        expiryDate: inDays(30), // Expiring soon
        batchNumber: 'CC-C4-2512',
      ),
      Product(
        id: '${productIdPrefix}09',
        name: 'BCAA Energy 2:1:1 390g',
        brand: 'XTEND',
        category: 'Pre-workout',
        flavor: 'Blue Raspberry Ice',
        size: '390g',
        barcode: '8964010100097',
        description:
            '7g BCAAs plus hydrating electrolytes to support intra-workout recovery.',
        price: 8500,
        purchasePrice: 6700,
        quantity: 11,
        minStockLevel: 5,
        expiryDate: inDays(210),
        batchNumber: 'XT-BC-2602',
      ),
      Product(
        id: '${productIdPrefix}10',
        name: 'Nitric Pump Pre-Workout 250g',
        brand: 'NutroJenix Labs',
        category: 'Pre-workout',
        flavor: 'Watermelon',
        size: '250g',
        barcode: '8964010100103',
        description:
            'Stimulant-free L-Citrulline pump formula ideal for evening training sessions.',
        price: 6900,
        purchasePrice: 5200,
        quantity: 0, // Out of stock
        minStockLevel: 4,
        expiryDate: inDays(195),
        batchNumber: 'NJ-NP-2601',
      ),
      Product(
        id: '${productIdPrefix}11',
        name: 'Opti-Men Multivitamin 90 Tabs',
        brand: 'Optimum Nutrition',
        category: 'Vitamins & Nutrition',
        size: '90 tablets',
        barcode: '8964010100110',
        description:
            'Daily nutrient optimization system with 75+ active vitamins, minerals, and amino acids.',
        price: 4500,
        purchasePrice: 3400,
        quantity: 22,
        minStockLevel: 6,
        expiryDate: inDays(480),
        batchNumber: 'ON-MV-2605',
      ),
      Product(
        id: '${productIdPrefix}12',
        name: 'Omega-3 Fish Oil 1000mg',
        brand: 'NOW Foods',
        category: 'Vitamins & Nutrition',
        size: '100 softgels',
        barcode: '8964010100127',
        description:
            'Molecularly distilled EPA/DHA softgels for joint, heart, and cognitive support.',
        price: 3600,
        purchasePrice: 2700,
        quantity: 18,
        minStockLevel: 6,
        expiryDate: inDays(52), // Expiring soon
        batchNumber: 'NW-FO-2511',
      ),
      Product(
        id: '${productIdPrefix}13',
        name: 'Electrolyte Hydration Powder 500g',
        brand: 'MyProtein',
        category: 'Vitamins & Nutrition',
        flavor: 'Lemon Lime',
        size: '500g',
        barcode: '8964010100134',
        description:
            'Essential sodium, potassium, and magnesium blend to replenish sweat loss.',
        price: 2600,
        purchasePrice: 1900,
        quantity: 3, // Low stock
        minStockLevel: 5,
        expiryDate: inDays(160),
        batchNumber: 'MP-EL-2603',
      ),
      Product(
        id: '${productIdPrefix}14',
        name: 'Classic Shaker Bottle 700ml',
        brand: 'BlenderBottle',
        category: 'Shakers & Bottles',
        flavor: 'Matte Black',
        size: '700ml',
        barcode: '8964010100141',
        description:
            'Leak-proof BPA-free shaker cup with stainless steel BlenderBall wire whisk.',
        price: 1400,
        purchasePrice: 850,
        quantity: 28,
        minStockLevel: 8,
        batchNumber: 'BB-SH-2601',
      ),
      Product(
        id: '${productIdPrefix}15',
        name: 'Insulated Gym Water Jug 2.2L',
        brand: 'NutroJenix Gear',
        category: 'Shakers & Bottles',
        flavor: 'Graphite',
        size: '2.2L',
        barcode: '8964010100158',
        description:
            'Heavy-duty half-gallon hydration jug with flip-top spout and carry handle.',
        price: 1950,
        purchasePrice: 1200,
        quantity: 0, // Out of stock
        minStockLevel: 5,
        batchNumber: 'NJ-JG-2602',
      ),
      Product(
        id: '${productIdPrefix}16',
        name: 'Padded Lifting Gloves (Medium)',
        brand: 'NutroJenix Gear',
        category: 'Gym Accessories',
        flavor: 'Black / Purple',
        size: 'Medium',
        barcode: '8964010100165',
        description:
            'Breathable mesh workout gloves with wrist wraps for grip comfort and protection.',
        price: 1850,
        purchasePrice: 1100,
        quantity: 15,
        minStockLevel: 5,
        batchNumber: 'NJ-LG-2601',
      ),
      Product(
        id: '${productIdPrefix}17',
        name: 'Cotton Lifting Straps (Pair)',
        brand: 'NutroJenix Gear',
        category: 'Gym Accessories',
        flavor: 'Black',
        size: 'One Size',
        barcode: '8964010100172',
        description:
            'Reinforced heavy-duty deadlift and pull straps with neoprene wrist padding.',
        price: 1200,
        purchasePrice: 700,
        quantity: 4, // Low stock
        minStockLevel: 5,
        batchNumber: 'NJ-LS-2601',
      ),
      Product(
        id: '${productIdPrefix}18',
        name: 'Resistance Bands Set (5 Levels)',
        brand: 'Fitness Pro',
        category: 'Gym Accessories',
        flavor: 'Multi-Color',
        size: '5-Piece Kit',
        barcode: '8964010100189',
        description:
            'Stackable resistance loop & tube bands with door anchor for mobility and home training.',
        price: 2800,
        purchasePrice: 1750,
        quantity: 19,
        minStockLevel: 5,
        batchNumber: 'FP-RB-2603',
      ),
    ];
  }

  static List<Product> _buildClothingProducts(String brandLabel) {
    return [
      Product(
        id: '${productIdPrefix}01',
        name: 'Classic Crewneck Cotton T-Shirt',
        brand: brandLabel,
        category: 'Tops',
        flavor: 'Jet Black',
        barcode: '8964020100010',
        description: '100% combed cotton breathable everyday crew-neck tee.',
        price: 1800,
        purchasePrice: 1050,
        quantity: 34,
        minStockLevel: 5,
        batchNumber: 'CL-TS-2601',
        sizeStock: {'XS': 4, 'S': 8, 'M': 10, 'L': 8, 'XL': 4},
      ),
      Product(
        id: '${productIdPrefix}02',
        name: 'Pique Slim-Fit Polo Shirt',
        brand: 'Urban Thread',
        category: 'Tops',
        flavor: 'Navy Blue',
        barcode: '8964020100027',
        description: 'Soft knit polo shirt with ribbed collar and two-button placket.',
        price: 2600,
        purchasePrice: 1550,
        quantity: 4, // Low stock
        minStockLevel: 4,
        batchNumber: 'UT-PL-2602',
        sizeStock: {'S': 1, 'M': 2, 'L': 1, 'XL': 0},
      ),
      Product(
        id: '${productIdPrefix}03',
        name: 'Floral Midi Summer Dress',
        brand: 'Velvet Loom',
        category: 'Tops',
        flavor: 'Ivory Floral',
        barcode: '8964020100034',
        description: 'Lightweight lawn-cotton midi dress ideal for warm weather.',
        price: 4800,
        purchasePrice: 3100,
        quantity: 12,
        minStockLevel: 3,
        batchNumber: 'VL-DR-2601',
        sizeStock: {'XS': 2, 'S': 4, 'M': 4, 'L': 2},
      ),
      Product(
        id: '${productIdPrefix}04',
        name: 'Embroidered Lawn Kurta',
        brand: 'Velvet Loom',
        category: 'Tops',
        flavor: 'Sage Green',
        barcode: '8964020100041',
        description: 'Tailored two-piece embroidered cotton kurta with straight sleeves.',
        price: 3900,
        purchasePrice: 2450,
        quantity: 0, // Out of stock
        minStockLevel: 4,
        batchNumber: 'VL-KR-2602',
        sizeStock: {'S': 0, 'M': 0, 'L': 0, 'XL': 0},
      ),
      Product(
        id: '${productIdPrefix}05',
        name: 'Stretch Slim-Fit Denim Jeans',
        brand: 'Indigo Lab',
        category: 'Bottoms',
        flavor: 'Dark Wash Blue',
        barcode: '8964020100058',
        description: 'Durable stretch denim jeans with tapered ankle fit.',
        price: 4200,
        purchasePrice: 2650,
        quantity: 21,
        minStockLevel: 4,
        batchNumber: 'IL-JN-2601',
        sizeStock: {'30W': 4, '32W': 7, '34W': 6, '36W': 4},
      ),
      Product(
        id: '${productIdPrefix}06',
        name: 'Relaxed Fleece Joggers',
        brand: 'Urban Thread',
        category: 'Bottoms',
        flavor: 'Heather Grey',
        barcode: '8964020100065',
        description: 'Brushed cotton-fleece joggers with drawstring waist and zip pockets.',
        price: 2950,
        purchasePrice: 1800,
        quantity: 3, // Low stock
        minStockLevel: 3,
        batchNumber: 'UT-JG-2603',
        sizeStock: {'S': 0, 'M': 1, 'L': 2, 'XL': 0},
      ),
      Product(
        id: '${productIdPrefix}07',
        name: 'Tailored Cotton Chino Trousers',
        brand: brandLabel,
        category: 'Bottoms',
        flavor: 'Khaki',
        barcode: '8964020100072',
        description: 'Smart-casual flat-front chinos with slight elastane comfort.',
        price: 3500,
        purchasePrice: 2200,
        quantity: 14,
        minStockLevel: 3,
        batchNumber: 'CL-CH-2601',
        sizeStock: {'30W': 3, '32W': 5, '34W': 4, '36W': 2},
      ),
      Product(
        id: '${productIdPrefix}08',
        name: 'Oversized Heavyweight Hoodie',
        brand: 'Northline Apparel',
        category: 'Outerwear',
        flavor: 'Charcoal',
        barcode: '8964020100089',
        description: '420 GSM fleece pullover hoodie with kangaroo pocket and drop shoulders.',
        price: 4600,
        purchasePrice: 2900,
        quantity: 16,
        minStockLevel: 3,
        batchNumber: 'NL-HD-2601',
        sizeStock: {'S': 3, 'M': 5, 'L': 5, 'XL': 3},
      ),
      Product(
        id: '${productIdPrefix}09',
        name: 'Zip-Up Fleece Jacket',
        brand: 'Northline Apparel',
        category: 'Outerwear',
        flavor: 'Olive Green',
        barcode: '8964020100096',
        description: 'Warm full-zip midweight jacket suitable for winter layering.',
        price: 5800,
        purchasePrice: 3800,
        quantity: 2, // Low stock
        minStockLevel: 3,
        batchNumber: 'NL-JK-2602',
        sizeStock: {'S': 0, 'M': 1, 'L': 1, 'XL': 0},
      ),
      Product(
        id: '${productIdPrefix}10',
        name: 'Classic Denim Trucker Jacket',
        brand: 'Indigo Lab',
        category: 'Outerwear',
        flavor: 'Mid Wash',
        barcode: '8964020100102',
        description: 'Button-front washed denim jacket with chest flap pockets.',
        price: 6400,
        purchasePrice: 4200,
        quantity: 0, // Out of stock
        minStockLevel: 3,
        batchNumber: 'IL-DJ-2601',
        sizeStock: {'S': 0, 'M': 0, 'L': 0, 'XL': 0},
      ),
      Product(
        id: '${productIdPrefix}11',
        name: 'Low-Top Everyday Sneakers',
        brand: 'Stride Co.',
        category: 'Footwear',
        flavor: 'Crisp White',
        barcode: '8964020100119',
        description: 'Cushioned rubber-sole court sneakers for daily wear.',
        price: 6200,
        purchasePrice: 3900,
        quantity: 13,
        minStockLevel: 2,
        batchNumber: 'SC-SN-2601',
        sizeStock: {'EU 40': 2, 'EU 41': 3, 'EU 42': 4, 'EU 43': 4},
      ),
      Product(
        id: '${productIdPrefix}12',
        name: 'Suede Chelsea Boots',
        brand: 'Stride Co.',
        category: 'Footwear',
        flavor: 'Espresso Brown',
        barcode: '8964020100126',
        description: 'Slip-on suede ankle boots with elastic side gussets.',
        price: 8900,
        purchasePrice: 5900,
        quantity: 3, // Low stock
        minStockLevel: 2,
        batchNumber: 'SC-CB-2602',
        sizeStock: {'EU 41': 1, 'EU 42': 2, 'EU 43': 0},
      ),
      Product(
        id: '${productIdPrefix}13',
        name: 'Knit Running Shoes',
        brand: 'Stride Co.',
        category: 'Footwear',
        flavor: 'Black / Grey',
        barcode: '8964020100133',
        description: 'Lightweight breathable mesh running shoes with EVA midsole.',
        price: 5400,
        purchasePrice: 3400,
        quantity: 0, // Out of stock
        minStockLevel: 3,
        batchNumber: 'SC-RS-2601',
        sizeStock: {'EU 40': 0, 'EU 41': 0, 'EU 42': 0, 'EU 43': 0},
      ),
      Product(
        id: '${productIdPrefix}14',
        name: 'Full-Grain Leather Belt',
        brand: brandLabel,
        category: 'Accessories',
        flavor: 'Tan Brown',
        size: '34–38',
        barcode: '8964020100140',
        description: 'Stitched leather dress belt with brushed metal buckle.',
        price: 2100,
        purchasePrice: 1200,
        quantity: 19,
        minStockLevel: 5,
        batchNumber: 'CL-BL-2601',
      ),
      Product(
        id: '${productIdPrefix}15',
        name: 'Minimalist Baseball Cap',
        brand: 'Urban Thread',
        category: 'Accessories',
        flavor: 'Washed Black',
        size: 'Adjustable',
        barcode: '8964020100157',
        description: 'Six-panel cotton twill cap with curved brim and metal clasp.',
        price: 1150,
        purchasePrice: 600,
        quantity: 27,
        minStockLevel: 8,
        batchNumber: 'UT-CP-2601',
      ),
      Product(
        id: '${productIdPrefix}16',
        name: 'Ankle Crew Socks (Pack of 3)',
        brand: 'Urban Thread',
        category: 'Other',
        flavor: 'Assorted Neutral',
        size: 'One Size',
        barcode: '8964020100164',
        description: 'Soft combed-cotton cushioned socks in black, white, and grey.',
        price: 950,
        purchasePrice: 480,
        quantity: 4, // Low stock
        minStockLevel: 8,
        batchNumber: 'UT-SK-2602',
      ),
    ];
  }

  static List<Product> _buildGroceryProducts(DateTime Function(int) inDays) {
    return [
      Product(
        id: '${productIdPrefix}01',
        name: 'Super Kernel Basmati Rice 5kg',
        brand: 'Guard',
        category: 'Grains & Staples',
        size: '5kg',
        barcode: '8964030100019',
        description: 'Aged long-grain aromatic basmati rice ideal for everyday meals.',
        price: 1950,
        purchasePrice: 1580,
        quantity: 24,
        minStockLevel: 6,
        expiryDate: inDays(300),
      ),
      Product(
        id: '${productIdPrefix}02',
        name: 'Pure Canola Cooking Oil 5L',
        brand: 'Dalda',
        category: 'Grains & Staples',
        size: '5L',
        barcode: '8964030100026',
        description: 'Cholesterol-free fortified cooking oil family bottle.',
        price: 2750,
        purchasePrice: 2350,
        quantity: 4, // Low stock
        minStockLevel: 6,
        expiryDate: inDays(180),
      ),
      Product(
        id: '${productIdPrefix}03',
        name: 'Full Cream UHT Milk 1L',
        brand: 'Olpers',
        category: 'Dairy & Bakery',
        size: '1L',
        barcode: '8964030100033',
        description: 'Pure homogenized full-cream milk tetra pack.',
        price: 340,
        purchasePrice: 295,
        quantity: 42,
        minStockLevel: 12,
        expiryDate: inDays(21), // Expiring soon
      ),
      Product(
        id: '${productIdPrefix}04',
        name: 'Whole Wheat Sandwich Bread',
        brand: 'Dawn',
        category: 'Dairy & Bakery',
        size: 'Large',
        barcode: '8964030100040',
        description: 'Freshly baked soft whole-wheat loaf.',
        price: 240,
        purchasePrice: 190,
        quantity: 0, // Out of stock
        minStockLevel: 8,
        expiryDate: inDays(5), // Expiring soon
      ),
      Product(
        id: '${productIdPrefix}05',
        name: 'Tapal Danedar Black Tea 900g',
        brand: 'Tapal',
        category: 'Beverages',
        size: '900g',
        barcode: '8964030100057',
        description: 'Rich granulated Kenyan black tea family pouch.',
        price: 1650,
        purchasePrice: 1380,
        quantity: 18,
        minStockLevel: 5,
        expiryDate: inDays(260),
      ),
      Product(
        id: '${productIdPrefix}06',
        name: 'Mango Nectar Juice 1L',
        brand: 'Nestle Fruita Vitals',
        category: 'Beverages',
        size: '1L',
        barcode: '8964030100064',
        description: 'Chilled mango fruit drink with no artificial colors.',
        price: 380,
        purchasePrice: 310,
        quantity: 3, // Low stock
        minStockLevel: 8,
        expiryDate: inDays(40), // Expiring soon
      ),
      Product(
        id: '${productIdPrefix}07',
        name: 'Salted Potato Crisps (Pack)',
        brand: 'Lays',
        category: 'Snacks',
        size: '120g',
        barcode: '8964030100071',
        description: 'Crispy kettle-cooked lightly salted potato chips.',
        price: 160,
        purchasePrice: 120,
        quantity: 35,
        minStockLevel: 10,
        expiryDate: inDays(95),
      ),
      Product(
        id: '${productIdPrefix}08',
        name: 'Roasted Almonds 250g',
        brand: 'Fresh Harvest',
        category: 'Snacks',
        size: '250g',
        barcode: '8964030100088',
        description: 'Crunchy lightly roasted premium whole almonds.',
        price: 980,
        purchasePrice: 740,
        quantity: 0, // Out of stock
        minStockLevel: 5,
        expiryDate: inDays(120),
      ),
      Product(
        id: '${productIdPrefix}09',
        name: 'Antibacterial Hand Wash 250ml',
        brand: 'Dettol',
        category: 'Personal Care',
        size: '250ml',
        barcode: '8964030100095',
        description: 'Liquid hand soap pump protecting against everyday germs.',
        price: 490,
        purchasePrice: 380,
        quantity: 14,
        minStockLevel: 5,
      ),
      Product(
        id: '${productIdPrefix}10',
        name: 'Herbal Shampoo 370ml',
        brand: 'Sunsilk',
        category: 'Personal Care',
        size: '370ml',
        barcode: '8964030100101',
        description: 'Nourishing everyday shampoo for smooth, strong hair.',
        price: 760,
        purchasePrice: 610,
        quantity: 4, // Low stock
        minStockLevel: 6,
      ),
      Product(
        id: '${productIdPrefix}11',
        name: 'Laundry Detergent Powder 2kg',
        brand: 'Surf Excel',
        category: 'Household',
        size: '2kg',
        barcode: '8964030100118',
        description: 'Deep-clean stain removal detergent for machine and hand wash.',
        price: 1180,
        purchasePrice: 970,
        quantity: 16,
        minStockLevel: 5,
      ),
      Product(
        id: '${productIdPrefix}12',
        name: 'Lemon Dishwash Liquid 500ml',
        brand: 'Lemon Max',
        category: 'Household',
        size: '500ml',
        barcode: '8964030100125',
        description: 'Grease-cutting concentrated dishwashing liquid.',
        price: 390,
        purchasePrice: 300,
        quantity: 22,
        minStockLevel: 6,
      ),
      Product(
        id: '${productIdPrefix}13',
        name: 'Whole Spices Garam Masala 100g',
        brand: 'National',
        category: 'Grains & Staples',
        size: '100g',
        barcode: '8964030100132',
        description: 'Aromatic roasted spice blend in sealed box.',
        price: 320,
        purchasePrice: 240,
        quantity: 19,
        minStockLevel: 6,
        expiryDate: inDays(190),
      ),
      Product(
        id: '${productIdPrefix}14',
        name: 'Mineral Water 1.5L (6-Pack)',
        brand: 'Nestle Pure Life',
        category: 'Beverages',
        size: '6 × 1.5L',
        barcode: '8964030100149',
        description: 'Purified drinking water sealed pack.',
        price: 620,
        purchasePrice: 490,
        quantity: 12,
        minStockLevel: 4,
      ),
      Product(
        id: '${productIdPrefix}15',
        name: 'Chocolate Cream Biscuits',
        brand: 'Peak Freans',
        category: 'Snacks',
        size: 'Family Pack',
        barcode: '8964030100156',
        description: 'Crunchy cocoa biscuits filled with rich chocolate cream.',
        price: 220,
        purchasePrice: 170,
        quantity: 28,
        minStockLevel: 10,
        expiryDate: inDays(50), // Expiring soon
      ),
      Product(
        id: '${productIdPrefix}16',
        name: 'Farm Fresh Brown Eggs (Dozen)',
        brand: 'Organic Valley',
        category: 'Dairy & Bakery',
        size: '12 pcs',
        barcode: '8964030100163',
        description: 'Daily farm-sourced protein-rich brown eggs.',
        price: 460,
        purchasePrice: 390,
        quantity: 3, // Low stock
        minStockLevel: 6,
        expiryDate: inDays(10), // Expiring soon
      ),
    ];
  }

  static List<Product> _buildElectronicsProducts() {
    return [
      Product(
        id: '${productIdPrefix}01',
        name: 'Wireless Noise-Cancelling Earbuds',
        brand: 'SoundCore',
        category: 'Audio',
        flavor: 'Matte Black',
        barcode: '8964040100018',
        description: 'Bluetooth 5.3 ANC earbuds with 32-hour charging case.',
        price: 9800,
        purchasePrice: 7100,
        quantity: 14,
        minStockLevel: 4,
      ),
      Product(
        id: '${productIdPrefix}02',
        name: '65W GaN Fast Wall Charger',
        brand: 'Anker',
        category: 'Chargers & Cables',
        size: 'USB-C PD',
        barcode: '8964040100025',
        description: 'Compact dual-port laptop and phone fast charger.',
        price: 6900,
        purchasePrice: 4900,
        quantity: 3, // Low stock
        minStockLevel: 5,
      ),
      Product(
        id: '${productIdPrefix}03',
        name: 'Braided USB-C to USB-C Cable 2m',
        brand: 'Baseus',
        category: 'Chargers & Cables',
        size: '100W · 2m',
        barcode: '8964040100032',
        description: 'Reinforced nylon braided fast-charging data cable.',
        price: 1650,
        purchasePrice: 950,
        quantity: 31,
        minStockLevel: 8,
      ),
      Product(
        id: '${productIdPrefix}04',
        name: '20,000mAh Fast Power Bank',
        brand: 'Xiaomi',
        category: 'Chargers & Cables',
        size: '22.5W',
        barcode: '8964040100049',
        description: 'High-capacity portable battery with dual USB output.',
        price: 7500,
        purchasePrice: 5400,
        quantity: 0, // Out of stock
        minStockLevel: 4,
      ),
      Product(
        id: '${productIdPrefix}05',
        name: 'Bluetooth Over-Ear Headphones',
        brand: 'JBL',
        category: 'Audio',
        flavor: 'Midnight Blue',
        barcode: '8964040100056',
        description: 'Foldable wireless headphones with deep bass and 40h battery.',
        price: 14500,
        purchasePrice: 10800,
        quantity: 9,
        minStockLevel: 4,
      ),
      Product(
        id: '${productIdPrefix}06',
        name: 'Ergonomic Wireless Mouse',
        brand: 'Logitech',
        category: 'Accessories',
        flavor: 'Graphite',
        barcode: '8964040100063',
        description: 'Quiet-click 2.4GHz optical mouse for work and study.',
        price: 3800,
        purchasePrice: 2600,
        quantity: 19,
        minStockLevel: 5,
      ),
      Product(
        id: '${productIdPrefix}07',
        name: 'Mechanical Gaming Keyboard',
        brand: 'Redragon',
        category: 'Accessories',
        size: 'TKL RGB',
        barcode: '8964040100070',
        description: 'Tenkeyless tactile switch keyboard with customizable backlight.',
        price: 8200,
        purchasePrice: 5900,
        quantity: 2, // Low stock
        minStockLevel: 4,
      ),
      Product(
        id: '${productIdPrefix}08',
        name: '10.4" Wi-Fi Study Tablet 128GB',
        brand: 'Samsung',
        category: 'Phones & Tablets',
        flavor: 'Silver',
        barcode: '8964040100087',
        description: 'Crisp WUXGA+ display tablet with long-lasting battery.',
        price: 54000,
        purchasePrice: 46500,
        quantity: 6,
        minStockLevel: 3,
      ),
      Product(
        id: '${productIdPrefix}09',
        name: 'Tempered Glass Screen Protector',
        brand: 'Spigen',
        category: 'Accessories',
        size: 'Universal 6.5"',
        barcode: '8964040100094',
        description: '9H hardness scratch-resistant anti-smudge glass.',
        price: 1200,
        purchasePrice: 520,
        quantity: 40,
        minStockLevel: 10,
      ),
      Product(
        id: '${productIdPrefix}10',
        name: 'NVMe M.2 SSD 1TB',
        brand: 'Kingston',
        category: 'Components',
        size: '1TB PCIe 4.0',
        barcode: '8964040100100',
        description: 'High-speed solid state drive for fast laptop boot times.',
        price: 18500,
        purchasePrice: 14900,
        quantity: 0, // Out of stock
        minStockLevel: 4,
      ),
      Product(
        id: '${productIdPrefix}11',
        name: '16GB DDR4 Laptop RAM Module',
        brand: 'Crucial',
        category: 'Components',
        size: '3200MHz',
        barcode: '8964040100117',
        description: 'Plug-and-play SO-DIMM memory upgrade kit.',
        price: 9200,
        purchasePrice: 7100,
        quantity: 11,
        minStockLevel: 4,
      ),
      Product(
        id: '${productIdPrefix}12',
        name: 'USB-C 6-in-1 Multiport Hub',
        brand: 'UGREEN',
        category: 'Other',
        size: 'HDMI + USB 3.0',
        barcode: '8964040100124',
        description: 'Aluminum adapter hub with 4K HDMI, SD reader, and PD passthrough.',
        price: 5400,
        purchasePrice: 3800,
        quantity: 4, // Low stock
        minStockLevel: 5,
      ),
      Product(
        id: '${productIdPrefix}13',
        name: 'Portable Bluetooth Speaker',
        brand: 'JBL',
        category: 'Audio',
        flavor: 'Teal',
        barcode: '8964040100131',
        description: 'IP67 waterproof pocket speaker with punchy audio.',
        price: 8900,
        purchasePrice: 6500,
        quantity: 12,
        minStockLevel: 4,
      ),
      Product(
        id: '${productIdPrefix}14',
        name: 'Smart Fitness Watch Band',
        brand: 'Amazfit',
        category: 'Phones & Tablets',
        flavor: 'Obsidian',
        barcode: '8964040100148',
        description: 'AMOLED smartwatch with heart-rate and sleep tracking.',
        price: 13800,
        purchasePrice: 10200,
        quantity: 7,
        minStockLevel: 3,
      ),
      Product(
        id: '${productIdPrefix}15',
        name: 'Adjustable Aluminum Laptop Stand',
        brand: 'Baseus',
        category: 'Accessories',
        flavor: 'Space Grey',
        barcode: '8964040100155',
        description: 'Foldable ergonomic desk stand with open cooling airflow.',
        price: 4200,
        purchasePrice: 2800,
        quantity: 15,
        minStockLevel: 4,
      ),
      Product(
        id: '${productIdPrefix}16',
        name: '128GB microSDXC Memory Card',
        brand: 'SanDisk',
        category: 'Components',
        size: 'UHS-I A1',
        barcode: '8964040100162',
        description: 'Reliable high-speed storage card for phones and cameras.',
        price: 2950,
        purchasePrice: 2100,
        quantity: 22,
        minStockLevel: 6,
      ),
    ];
  }

  static List<Product> _buildPharmacyProducts(DateTime Function(int) inDays) {
    return [
      Product(
        id: '${productIdPrefix}01',
        name: 'Paracetamol 500mg Tablets',
        brand: 'Panadol',
        category: 'Medicines',
        size: 'Pack of 20',
        barcode: '8964050100017',
        description: 'Fast relief for mild to moderate fever and headache.',
        price: 120,
        purchasePrice: 92,
        quantity: 65,
        minStockLevel: 20,
        expiryDate: inDays(310),
      ),
      Product(
        id: '${productIdPrefix}02',
        name: 'Vitamin C 1000mg Effervescent',
        brand: 'Cac-1000 Plus',
        category: 'Vitamins',
        flavor: 'Orange',
        size: '10 tablets',
        barcode: '8964050100024',
        description: 'Immune and energy support effervescent supplement.',
        price: 420,
        purchasePrice: 340,
        quantity: 5, // Low stock
        minStockLevel: 8,
        expiryDate: inDays(32), // Expiring soon
      ),
      Product(
        id: '${productIdPrefix}03',
        name: 'Digital Fever Thermometer',
        brand: 'Omron',
        category: 'Devices',
        size: 'Water-Resistant',
        barcode: '8964050100031',
        description: 'Fast-read clinical digital thermometer with memory recall.',
        price: 1150,
        purchasePrice: 820,
        quantity: 12,
        minStockLevel: 4,
      ),
      Product(
        id: '${productIdPrefix}04',
        name: 'Automatic BP Monitor',
        brand: 'Omron',
        category: 'Devices',
        size: 'Upper Arm',
        barcode: '8964050100048',
        description: 'One-touch digital blood pressure monitor with cuff.',
        price: 9800,
        purchasePrice: 7600,
        quantity: 0, // Out of stock
        minStockLevel: 3,
      ),
      Product(
        id: '${productIdPrefix}05',
        name: 'Antiseptic Solution 250ml',
        brand: 'Dettol',
        category: 'First Aid',
        size: '250ml',
        barcode: '8964050100055',
        description: 'Trusted antiseptic liquid for minor cuts and scrapes.',
        price: 480,
        purchasePrice: 380,
        quantity: 18,
        minStockLevel: 6,
        expiryDate: inDays(210),
      ),
      Product(
        id: '${productIdPrefix}06',
        name: 'Sterile Adhesive Bandages',
        brand: 'Band-Aid',
        category: 'First Aid',
        size: 'Box of 30',
        barcode: '8964050100062',
        description: 'Breathable assorted-size wound care strips.',
        price: 360,
        purchasePrice: 260,
        quantity: 4, // Low stock
        minStockLevel: 8,
      ),
      Product(
        id: '${productIdPrefix}07',
        name: 'Daily Multivitamin Gummies',
        brand: 'Centrum',
        category: 'Vitamins',
        flavor: 'Berry',
        size: '60 gummies',
        barcode: '8964050100079',
        description: 'Essential vitamins A, C, D, and zinc in chewable form.',
        price: 2950,
        purchasePrice: 2250,
        quantity: 14,
        minStockLevel: 5,
        expiryDate: inDays(45), // Expiring soon
      ),
      Product(
        id: '${productIdPrefix}08',
        name: 'Oral Rehydration Salts (ORS)',
        brand: 'Searle',
        category: 'Medicines',
        size: '10 sachets',
        barcode: '8964050100086',
        description: 'Electrolyte replenishment sachets for hydration.',
        price: 260,
        purchasePrice: 205,
        quantity: 28,
        minStockLevel: 10,
        expiryDate: inDays(195),
      ),
      Product(
        id: '${productIdPrefix}09',
        name: 'Gentle Baby Lotion 200ml',
        brand: "Johnson's",
        category: 'Baby Care',
        size: '200ml',
        barcode: '8964050100093',
        description: 'Hypoallergenic moisturizing lotion for delicate skin.',
        price: 690,
        purchasePrice: 540,
        quantity: 16,
        minStockLevel: 5,
        expiryDate: inDays(280),
      ),
      Product(
        id: '${productIdPrefix}10',
        name: 'Infant Diaper Rash Cream 50g',
        brand: 'Sudocrem',
        category: 'Baby Care',
        size: '50g',
        barcode: '8964050100109',
        description: 'Soothing barrier cream for sensitive skin protection.',
        price: 1250,
        purchasePrice: 960,
        quantity: 2, // Low stock
        minStockLevel: 5,
        expiryDate: inDays(150),
      ),
      Product(
        id: '${productIdPrefix}11',
        name: 'Alcohol Hand Sanitizer 100ml',
        brand: 'Lifebuoy',
        category: 'Personal Care',
        size: '100ml',
        barcode: '8964050100116',
        description: 'Quick-dry pocket sanitizer gel with aloe vera.',
        price: 280,
        purchasePrice: 210,
        quantity: 32,
        minStockLevel: 10,
      ),
      Product(
        id: '${productIdPrefix}12',
        name: 'Moisturizing Lip Balm SPF 15',
        brand: 'Vaseline',
        category: 'Personal Care',
        size: '4.8g',
        barcode: '8964050100123',
        description: 'Everyday dry-lip repair balm with sun protection.',
        price: 390,
        purchasePrice: 280,
        quantity: 0, // Out of stock
        minStockLevel: 6,
      ),
      Product(
        id: '${productIdPrefix}13',
        name: 'Elastic Crepe Bandage 4"',
        brand: 'MedLife',
        category: 'First Aid',
        size: '4 inch',
        barcode: '8964050100130',
        description: 'Washable compression wrap with metal clips.',
        price: 290,
        purchasePrice: 195,
        quantity: 21,
        minStockLevel: 6,
      ),
      Product(
        id: '${productIdPrefix}14',
        name: 'Vitamin D3 2000 IU Softgels',
        brand: 'Nature Made',
        category: 'Vitamins',
        size: '90 softgels',
        barcode: '8964050100147',
        description: 'Supports bone, teeth, and immune system health.',
        price: 2400,
        purchasePrice: 1850,
        quantity: 11,
        minStockLevel: 4,
        expiryDate: inDays(25), // Expiring soon
      ),
      Product(
        id: '${productIdPrefix}15',
        name: 'Fingertip Pulse Oximeter',
        brand: 'Beurer',
        category: 'Devices',
        size: 'OLED Display',
        barcode: '8964050100154',
        description: 'Portable SpO2 and pulse rate reader.',
        price: 3600,
        purchasePrice: 2700,
        quantity: 7,
        minStockLevel: 3,
      ),
      Product(
        id: '${productIdPrefix}16',
        name: 'Cough Relief Syrup 120ml',
        brand: 'Prospan',
        category: 'Medicines',
        size: '120ml',
        barcode: '8964050100161',
        description: 'Soothing ivy-leaf herbal cough syrup.',
        price: 540,
        purchasePrice: 420,
        quantity: 15,
        minStockLevel: 5,
        expiryDate: inDays(180),
      ),
    ];
  }

  static List<Product> _buildGeneralRetailProducts(String brandLabel) {
    return [
      Product(
        id: '${productIdPrefix}01',
        name: 'Stainless Insulated Flask 750ml',
        brand: brandLabel,
        category: 'Popular',
        flavor: 'Matte Black',
        barcode: '8964060100016',
        description: 'Double-wall vacuum flask keeping drinks cold or hot for 12h.',
        price: 2400,
        purchasePrice: 1500,
        quantity: 22,
        minStockLevel: 6,
      ),
      Product(
        id: '${productIdPrefix}02',
        name: 'Hardcover Ruled Notebook A5',
        brand: 'Moleskine Style',
        category: 'Consumables',
        size: '192 pages',
        barcode: '8964060100023',
        description: 'Smooth ivory paper journal with ribbon bookmark.',
        price: 950,
        purchasePrice: 540,
        quantity: 35,
        minStockLevel: 10,
      ),
      Product(
        id: '${productIdPrefix}03',
        name: 'Rechargeable LED Desk Lamp',
        brand: brandLabel,
        category: 'Equipment',
        size: '3 Brightness Modes',
        barcode: '8964060100030',
        description: 'Foldable eye-care study lamp with USB charging.',
        price: 3200,
        purchasePrice: 2100,
        quantity: 4, // Low stock
        minStockLevel: 6,
      ),
      Product(
        id: '${productIdPrefix}04',
        name: 'Everyday Canvas Backpack',
        brand: 'TrailCraft',
        category: 'Popular',
        flavor: 'Charcoal',
        size: '22L',
        barcode: '8964060100047',
        description: 'Water-resistant commuter backpack with laptop sleeve.',
        price: 4500,
        purchasePrice: 2900,
        quantity: 12,
        minStockLevel: 4,
      ),
      Product(
        id: '${productIdPrefix}05',
        name: 'Ceramic Coffee Mug 350ml',
        brand: brandLabel,
        category: 'Popular',
        flavor: 'Cream White',
        barcode: '8964060100054',
        description: 'Dishwasher-safe matte stoneware coffee mug.',
        price: 680,
        purchasePrice: 360,
        quantity: 28,
        minStockLevel: 8,
      ),
      Product(
        id: '${productIdPrefix}06',
        name: 'Compact Folding Umbrella',
        brand: 'WeatherShield',
        category: 'Seasonal',
        flavor: 'Navy',
        barcode: '8964060100061',
        description: 'Windproof auto-open travel umbrella with sleeve.',
        price: 1750,
        purchasePrice: 1050,
        quantity: 0, // Out of stock
        minStockLevel: 5,
      ),
      Product(
        id: '${productIdPrefix}07',
        name: 'Gel Ink Pens (Pack of 12)',
        brand: 'Pilot Style',
        category: 'Consumables',
        flavor: 'Blue Ink',
        barcode: '8964060100078',
        description: 'Smooth 0.5mm quick-dry gel pens for school and office.',
        price: 820,
        purchasePrice: 480,
        quantity: 40,
        minStockLevel: 10,
      ),
      Product(
        id: '${productIdPrefix}08',
        name: 'Microfiber Cleaning Cloth Set',
        brand: brandLabel,
        category: 'Consumables',
        size: 'Pack of 5',
        barcode: '8964060100085',
        description: 'Lint-free absorbent cloths for home and electronics.',
        price: 750,
        purchasePrice: 410,
        quantity: 3, // Low stock
        minStockLevel: 8,
      ),
      Product(
        id: '${productIdPrefix}09',
        name: 'Portable Mini Desk Fan',
        brand: 'BreezePro',
        category: 'Seasonal',
        size: 'USB-C',
        barcode: '8964060100092',
        description: 'Quiet 4-speed rechargeable personal desk fan.',
        price: 2650,
        purchasePrice: 1700,
        quantity: 14,
        minStockLevel: 4,
      ),
      Product(
        id: '${productIdPrefix}10',
        name: 'Acrylic Desk Organizer Tray',
        brand: brandLabel,
        category: 'Accessories',
        size: '6 Compartments',
        barcode: '8964060100108',
        description: 'Clear countertop storage tray for pens and accessories.',
        price: 1450,
        purchasePrice: 820,
        quantity: 16,
        minStockLevel: 5,
      ),
      Product(
        id: '${productIdPrefix}11',
        name: 'Heavy-Duty Tote Shopping Bag',
        brand: brandLabel,
        category: 'Accessories',
        flavor: 'Natural Canvas',
        barcode: '8964060100115',
        description: 'Reusable cotton canvas tote with reinforced handles.',
        price: 890,
        purchasePrice: 460,
        quantity: 2, // Low stock
        minStockLevel: 6,
      ),
      Product(
        id: '${productIdPrefix}12',
        name: 'AA Alkaline Batteries (8-Pack)',
        brand: 'Duracell',
        category: 'Consumables',
        size: '8 pcs',
        barcode: '8964060100122',
        description: 'Long-lasting household alkaline batteries.',
        price: 1180,
        purchasePrice: 890,
        quantity: 19,
        minStockLevel: 6,
      ),
      Product(
        id: '${productIdPrefix}13',
        name: 'Travel Toiletry Pouch',
        brand: 'TrailCraft',
        category: 'Accessories',
        flavor: 'Olive',
        barcode: '8964060100139',
        description: 'Compact zip organizer for toiletries and cables.',
        price: 1600,
        purchasePrice: 950,
        quantity: 11,
        minStockLevel: 4,
      ),
      Product(
        id: '${productIdPrefix}14',
        name: 'Digital Kitchen Timer',
        brand: brandLabel,
        category: 'Equipment',
        size: 'Magnetic Back',
        barcode: '8964060100146',
        description: 'Clear LCD countdown timer with loud alarm chime.',
        price: 1100,
        purchasePrice: 650,
        quantity: 0, // Out of stock
        minStockLevel: 4,
      ),
      Product(
        id: '${productIdPrefix}15',
        name: 'Cotton Bath Towel (Large)',
        brand: 'SoftWeave',
        category: 'Other',
        flavor: 'Slate Grey',
        barcode: '8964060100153',
        description: 'Plush absorbent 500 GSM everyday bath towel.',
        price: 2150,
        purchasePrice: 1350,
        quantity: 15,
        minStockLevel: 5,
      ),
      Product(
        id: '${productIdPrefix}16',
        name: 'Insulated Lunch Box',
        brand: brandLabel,
        category: 'Popular',
        size: '1.2L',
        barcode: '8964060100160',
        description: 'Leak-resistant 3-compartment stainless lunch container.',
        price: 2800,
        purchasePrice: 1850,
        quantity: 13,
        minStockLevel: 4,
      ),
    ];
  }

  /// Generates 18 realistic completed sales over the last 14 days
  /// (including multiple sales today so Dashboard & Reports populate immediately).
  /// Revenue, subtotals, discounts, and best sellers are computed directly from items.
  static List<Sale> buildSampleSales(
    List<Product> products, {
    int startNumber = 0,
    DateTime? now,
  }) {
    if (products.isEmpty) return const [];
    final base = now ?? DateTime.now();
    final rnd = math.Random(42);
    final sales = <Sale>[];

    // Spread transactions over the past 14 days (oldest first) with extra activity today.
    final dayOffsets = <int>[
      13,
      12,
      11,
      10,
      9,
      8,
      7,
      6,
      6,
      5,
      4,
      3,
      2,
      1,
      0,
      0,
      0,
      0,
    ];

    var seq = startNumber;
    for (var i = 0; i < dayOffsets.length; i++) {
      final daysAgo = dayOffsets[i];
      final lineCount = 1 + rnd.nextInt(3);
      final used = <int>{};
      final items = <SaleItem>[];

      for (var l = 0; l < lineCount; l++) {
        // Skew picks slightly toward popular products at the top of the list.
        final pick = (rnd.nextDouble() * rnd.nextDouble() * products.length)
            .floor()
            .clamp(0, products.length - 1);
        if (!used.add(pick)) continue;
        final p = products[pick];
        final qty = p.price >= 15000 ? 1 : (1 + rnd.nextInt(2));
        String? pickedSize;
        if (p.hasSizeVariants) {
          final sizeKeys = p.sizeStock!.keys.toList();
          pickedSize = sizeKeys[rnd.nextInt(sizeKeys.length)];
        }
        items.add(
          SaleItem(
            productId: p.id,
            name: p.name,
            details: p.detailsLine,
            category: p.category,
            unitPrice: p.price,
            unitCost: p.purchasePrice,
            quantity: qty,
            selectedSize: pickedSize,
          ),
        );
      }
      if (items.isEmpty) continue;

      var date = DateTime(
        base.year,
        base.month,
        base.day - daysAgo,
        10 + rnd.nextInt(10),
        rnd.nextInt(58),
      );
      if (date.isAfter(base)) {
        date = base.subtract(Duration(minutes: 10 + (i * 17) % 180));
      }

      seq++;
      final discount = (i % 6 == 0) ? 5.0 : (i % 9 == 0 ? 10.0 : 0.0);
      final payment = paymentMethods[i % paymentMethods.length];

      sales.add(
        Sale(
          id: '$saleIdPrefix${(i + 1).toString().padLeft(2, '0')}',
          number: seq,
          date: date,
          items: items,
          discountPercent: discount,
          paymentMethod: payment,
        ),
      );
    }

    return sales;
  }
}
