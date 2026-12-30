import 'package:flutter_test/flutter_test.dart';
import 'package:smart_inventory_app/main.dart';
import 'package:smart_inventory_app/services/demo_data_service.dart';

void main() {
  test('NutroJenix Supplements & Fitness generates 18 supplement products with mixed stock & expiry', () {
    final now = DateTime(2026, 12, 20, 12, 0);
    final products = DemoDataService.buildSampleProducts(
      businessType: 'Supplements & Fitness',
      shopName: 'NutroJenix',
      categories: const [
        'Protein',
        'Creatine',
        'Pre-workout',
        'Vitamins & Nutrition',
        'Shakers & Bottles',
        'Gym Accessories',
      ],
      now: now,
    );

    expect(products.length, inInclusiveRange(15, 20));
    expect(products.map((p) => p.id).toSet().length, products.length);
    expect(products.map((p) => p.barcode).whereType<String>().toSet().length,
        products.length);

    for (final p in products) {
      expect(DemoDataService.isDemoProductId(p.id), isTrue);
      expect(p.price, greaterThan(p.purchasePrice!));
    }

    expect(products.any((p) => p.isInStock), isTrue, reason: 'Healthy stock');
    expect(products.any((p) => p.isLowStock), isTrue, reason: 'Low stock');
    expect(products.any((p) => p.isOutOfStock), isTrue, reason: 'Out of stock');
    expect(products.any((p) => p.isExpiringSoon), isTrue, reason: 'Expiring soon');
    expect(products.any((p) => p.name.toLowerCase().contains('whey')), isTrue);
  });

  test('Clothing & Apparel generates clothing products and NO supplement products', () {
    final now = DateTime(2026, 12, 20, 12, 0);
    final clothingProducts = DemoDataService.buildSampleProducts(
      businessType: 'Clothing & Apparel',
      shopName: 'Style Loom',
      categories: const ['Tops', 'Bottoms', 'Footwear', 'Outerwear', 'Accessories', 'Other'],
      now: now,
    );

    expect(clothingProducts.length, inInclusiveRange(15, 20));
    expect(clothingProducts.map((p) => p.barcode).whereType<String>().toSet().length,
        clothingProducts.length);

    final names = clothingProducts.map((p) => p.name.toLowerCase()).toList();
    expect(names.any((n) => n.contains('t-shirt')), isTrue);
    expect(names.any((n) => n.contains('jeans')), isTrue);
    expect(names.any((n) => n.contains('hoodie')), isTrue);
    expect(names.any((n) => n.contains('dress')), isTrue);
    expect(names.any((n) => n.contains('sneakers') || n.contains('shoes')), isTrue);

    // Must never contain NutroJenix / supplement items.
    expect(names.any((n) => n.contains('whey')), isFalse);
    expect(names.any((n) => n.contains('creatine')), isFalse);
    expect(names.any((n) => n.contains('pre-workout')), isFalse);
    expect(clothingProducts.any((p) => p.brand.toLowerCase().contains('nutrojenix')), isFalse);

    expect(clothingProducts.any((p) => p.isInStock), isTrue);
    expect(clothingProducts.any((p) => p.isLowStock), isTrue);
    expect(clothingProducts.any((p) => p.isOutOfStock), isTrue);

    // Apparel & footwear demo items must include per-size stock variants.
    final tee = clothingProducts.firstWhere((p) => p.name.contains('T-Shirt'));
    expect(tee.hasSizeVariants, isTrue);
    expect(tee.sizeStock, containsPair('M', 10));
    final jeans = clothingProducts.firstWhere((p) => p.name.contains('Jeans'));
    expect(jeans.hasSizeVariants, isTrue);
    final shoes = clothingProducts.firstWhere((p) => p.name.contains('Sneakers'));
    expect(shoes.hasSizeVariants, isTrue);

    // Sales generated for Clothing only reference clothing products.
    final clothingSales = DemoDataService.buildSampleSales(clothingProducts, now: now);
    final clothingNames = clothingProducts.map((p) => p.name).toSet();
    for (final s in clothingSales) {
      for (final item in s.items) {
        expect(clothingNames.contains(item.name), isTrue);
      }
    }
  });

  test('resolveBusinessKind infers type from businessType, categories, shopName, and neutral fallback', () {
    expect(
      DemoDataService.resolveBusinessKind(businessType: 'Clothing & Apparel'),
      DemoBusinessKind.clothing,
    );
    expect(
      DemoDataService.resolveBusinessKind(
        businessType: '',
        categories: const ['Tops', 'Bottoms', 'Footwear'],
      ),
      DemoBusinessKind.clothing,
    );
    expect(
      DemoDataService.resolveBusinessKind(
        businessType: '',
        shopName: 'Urban Fashion House',
      ),
      DemoBusinessKind.clothing,
    );
    expect(
      DemoDataService.resolveBusinessKind(
        businessType: 'Supplements & Fitness',
        shopName: 'NutroJenix',
      ),
      DemoBusinessKind.supplements,
    );
    expect(
      DemoDataService.resolveBusinessKind(businessType: 'Grocery & Mart'),
      DemoBusinessKind.grocery,
    );
    expect(
      DemoDataService.resolveBusinessKind(businessType: 'Electronics & Tech'),
      DemoBusinessKind.electronics,
    );
    expect(
      DemoDataService.resolveBusinessKind(businessType: 'Pharmacy & Health'),
      DemoBusinessKind.pharmacy,
    );
    expect(
      DemoDataService.resolveBusinessKind(
        businessType: '',
        shopName: 'Corner Store',
      ),
      DemoBusinessKind.general,
    );
  });

  test('Sales totals, discounts, payment methods, and barcodes stay isolated per business', () {
    final now = DateTime(2026, 12, 20, 18, 0);
    final supp = DemoDataService.buildSampleProducts(
      businessType: 'Supplements & Fitness',
      shopName: 'NutroJenix',
      now: now,
    );
    final cloth = DemoDataService.buildSampleProducts(
      businessType: 'Clothing & Apparel',
      shopName: 'Style Loom',
      now: now,
    );

    final suppBarcodes = supp.map((p) => p.barcode).toSet();
    final clothBarcodes = cloth.map((p) => p.barcode).toSet();
    expect(suppBarcodes.intersection(clothBarcodes), isEmpty);

    final sales = DemoDataService.buildSampleSales(
      supp,
      startNumber: 10,
      now: now,
    );

    expect(sales.length, greaterThanOrEqualTo(15));
    expect(sales.first.number, 11);
    expect(sales.map((s) => s.paymentMethod).whereType<String>().toSet().length,
        greaterThanOrEqualTo(3));

    for (final s in sales) {
      expect(DemoDataService.isDemoSaleId(s.id), isTrue);
      final expectedSubtotal = s.items.fold<double>(0, (sum, i) => sum + i.lineTotal);
      expect(s.subtotal, expectedSubtotal);
      expect(s.total, s.subtotal - s.discountAmount);
      expect(s.date.isAfter(now), isFalse);
      final roundTrip = Sale.fromJson(s.toJson());
      expect(roundTrip.paymentMethod, s.paymentMethod);
    }

    expect(sales.any((s) => sameDay(s.date, now)), isTrue);
  });

  test('DemoDataService detection ignores real business records', () {
    final realProduct = Product(
      id: 'real_product_1',
      name: 'Custom Item',
      category: 'Tops',
      price: 5000,
      quantity: 10,
    );
    final realSale = Sale(
      id: 'real_sale_1',
      number: 1,
      date: DateTime.now(),
      items: const [],
    );

    expect(DemoDataService.isDemoProductId(realProduct.id), isFalse);
    expect(DemoDataService.isDemoSaleId(realSale.id), isFalse);
    expect(DemoDataService.hasDemoData([realProduct], [realSale]), isFalse);
  });
}
