import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:smart_inventory_app/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  test('Product sizeStock computes total quantity, JSON round-trip, and size alerts', () {
    final shirt = Product(
      id: 'cloth_1',
      name: 'Black T-Shirt',
      brand: 'Style Loom',
      category: 'Tops',
      price: 1800,
      purchasePrice: 1000,
      quantity: 26,
      minStockLevel: 5,
      sizeStock: const {'S': 5, 'M': 10, 'L': 8, 'XL': 3},
    );

    expect(shirt.hasSizeVariants, isTrue);
    expect(shirt.stockForSize('M'), 10);
    expect(shirt.stockForSize('XL'), 3);
    expect(shirt.lowStockSizes, containsAll(['S', 'XL']));
    expect(shirt.isLowStock, isTrue);
    expect(shirt.needsAttention, isTrue);
    expect(alertReasonText(shirt), contains('Low:'));
    expect(alertReasonText(shirt), contains('XL (3)'));

    final roundTrip = Product.fromJson(shirt.toJson());
    expect(roundTrip.sizeStock, {'S': 5, 'M': 10, 'L': 8, 'XL': 3});
    expect(roundTrip.quantity, 26);

    // Out-of-stock individual size triggers alert even when other sizes have stock.
    final outSizeShirt = Product(
      id: 'cloth_2',
      name: 'Hoodie',
      category: 'Outerwear',
      price: 4200,
      quantity: 10,
      minStockLevel: 3,
      sizeStock: const {'S': 0, 'M': 10},
    );
    expect(outSizeShirt.isOutOfStock, isFalse);
    expect(outSizeShirt.isLowStock, isTrue);
    expect(outSizeShirt.outOfStockSizes, ['S']);
    expect(alertReasonText(outSizeShirt), contains('Out: S'));
  });

  test('Non-clothing products and businesses are completely unaffected', () {
    expect(isClothingBusiness('Clothing & Apparel'), isTrue);
    expect(isClothingBusiness('Supplements & Fitness'), isFalse);
    expect(isClothingBusiness('Grocery & Mart'), isFalse);
    expect(isClothingBusiness('Electronics & Tech'), isFalse);
    expect(isClothingBusiness('Pharmacy & Health'), isFalse);
    expect(isClothingBusiness('General Retail'), isFalse);

    final whey = Product(
      id: 'supp_1',
      name: 'Whey Protein 2kg',
      brand: 'Optimum Nutrition',
      category: 'Protein',
      price: 22000,
      quantity: 12,
      minStockLevel: 5,
    );
    final json = whey.toJson();
    expect(json.containsKey('sizeStock'), isFalse);
    expect(Product.fromJson(json).hasSizeVariants, isFalse);
    expect(SaleItem.fromJson(const SaleItem(
      productId: 'supp_1',
      name: 'Whey Protein 2kg',
      unitPrice: 22000,
      quantity: 1,
    ).toJson()).selectedSize, isNull);
  });

  testWidgets('ProductFormDialog shows size variants ONLY for Clothing & Apparel', (tester) async {
    // 1. NutroJenix / Supplements business -> toggle hidden
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(useMaterial3: true),
        home: Scaffold(
          body: ProductFormDialog(
            allowSizeVariants: false,
            onSave: (_) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Enable size variants'), findsNothing);

    // 2. Clothing business -> toggle visible
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(useMaterial3: true),
        home: Scaffold(
          body: ProductFormDialog(
            allowSizeVariants: true,
            availableCategories: const ['Tops', 'Bottoms', 'Footwear'],
            onSave: (_) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Enable size variants'), findsOneWidget);
  });

  testWidgets('SalesView adds separate cart lines per size and sends selectedSize on checkout', (tester) async {
    List<SaleItem>? capturedItems;
    final shirt = Product(
      id: 'tshirt_1',
      name: 'Black T-Shirt',
      brand: 'Style Loom',
      category: 'Tops',
      price: 1800,
      quantity: 18,
      minStockLevel: 3,
      sizeStock: const {'S': 0, 'M': 10, 'L': 8},
    );

    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1280, 800);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(useMaterial3: true),
        home: Scaffold(
          body: SalesView(
            products: [shirt],
            sales: const [],
            shopName: 'Style Loom',
            categories: const ['Tops'],
            onConfirmSale: (items, discount) async {
              capturedItems = items;
              return Sale(
                id: 'sale_1',
                number: 1,
                date: DateTime.now(),
                items: items,
                discountPercent: discount,
              );
            },
            onLoadSamples: () {},
            onClearSales: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Open size picker and pick M
    await tester.tap(find.text('Size'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('M'));
    await tester.pumpAndSettle();

    // Open size picker again and pick L
    await tester.tap(find.text('Size (1)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('L'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Size M'), findsOneWidget);
    expect(find.textContaining('Size L'), findsOneWidget);

    await tester.tap(find.text('Confirm sale'));
    await tester.pumpAndSettle();

    expect(capturedItems, isNotNull);
    expect(capturedItems!.length, 2);
    expect(capturedItems!.map((i) => i.selectedSize).toSet(), {'M', 'L'});
    expect(capturedItems!.every((i) => i.productId == 'tshirt_1'), isTrue);
  });

  testWidgets('Restock sheet lets user pick a specific size (XL)', (tester) async {
    int? savedQty;
    String? savedSize;
    final shirt = Product(
      id: 'tshirt_1',
      name: 'Black T-Shirt',
      category: 'Tops',
      price: 1800,
      quantity: 26,
      minStockLevel: 5,
      sizeStock: const {'S': 5, 'M': 10, 'L': 8, 'XL': 3},
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(useMaterial3: true),
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () => showRestockSheet(
                  context,
                  shirt,
                  (added, expiry, {size}) {
                    savedQty = added;
                    savedSize = size;
                  },
                ),
                child: const Text('Restock'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Restock'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('XL (3)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('+10'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save restock'));
    await tester.pumpAndSettle();

    expect(savedQty, 10);
    expect(savedSize, 'XL');
  });
}
