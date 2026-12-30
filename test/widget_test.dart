import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:smart_inventory_app/main.dart';
import 'package:smart_inventory_app/widgets/saas_ui.dart';

List<Product> _sampleProducts() {
  final now = DateTime.now();
  return [
    Product(
      id: 'p1',
      name: 'Whey Protein Isolate 2kg',
      brand: 'Optimum Nutrition',
      flavor: 'Chocolate',
      size: '2kg',
      category: 'Protein',
      price: 22000,
      purchasePrice: 18500,
      quantity: 12,
      minStockLevel: 5,
      barcode: '748927058017',
      expiryDate: now.add(const Duration(days: 120)),
    ),
    Product(
      id: 'p2',
      name: 'Pre-Workout C4',
      brand: 'Cellucor',
      flavor: 'Fruit Punch',
      size: '300g',
      category: 'Pre-workout',
      price: 7800,
      purchasePrice: 6000,
      quantity: 3,
      minStockLevel: 5,
      expiryDate: now.add(const Duration(days: 15)),
    ),
    Product(
      id: 'p3',
      name: 'Protein Shaker 700ml',
      brand: 'BlenderBottle',
      category: 'Shakers & Bottles',
      price: 1200,
      quantity: 0,
      minStockLevel: 5,
    ),
  ];
}

List<Sale> _sampleSales() {
  final now = DateTime.now();
  return [
    Sale(
      id: 's1',
      number: 101,
      date: now,
      discountPercent: 5,
      items: const [
        SaleItem(
          productId: 'p1',
          name: 'Whey Protein Isolate 2kg',
          details: 'Optimum Nutrition · Chocolate',
          category: 'Protein',
          unitPrice: 22000,
          unitCost: 18500,
          quantity: 1,
        ),
      ],
    ),
    Sale(
      id: 's2',
      number: 100,
      date: now.subtract(const Duration(days: 2)),
      items: const [
        SaleItem(
          productId: 'p2',
          name: 'Pre-Workout C4',
          details: 'Cellucor · Fruit Punch',
          category: 'Pre-workout',
          unitPrice: 7800,
          unitCost: 6000,
          quantity: 2,
        ),
      ],
    ),
  ];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  testWidgets('Redesigned screens render without overflow across viewports', (
    WidgetTester tester,
  ) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetViewInsets);

    final products = _sampleProducts();
    final sales = _sampleSales();

    final viewports = [
      const Size(360, 800), // Compact phone
      const Size(412, 915), // Standard Android phone
      const Size(800, 1024), // Tablet
      const Size(1280, 800), // Desktop
    ];

    for (final size in viewports) {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      tester.view.viewInsets = FakeViewPadding();

      // 1. DashboardView
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(useMaterial3: true),
          home: Scaffold(
            backgroundColor: AppColors.backgroundCream,
            body: DashboardView(
              products: products,
              sales: sales,
              shopName: 'FitStore Hub',
              ownerName: 'Alex Rivera',
              businessType: 'Fitness & Supplements',
              onAddProductPressed: () {},
              onScanProduct: () {},
              onOpenAlerts: () {},
              onOpenInventory: () {},
              onRestock: (_) {},
              onNewSale: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'Dashboard at $size');

      // 2. InventoryView
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(useMaterial3: true),
          home: Scaffold(
            backgroundColor: AppColors.backgroundCream,
            body: InventoryView(
              products: products,
              onAddProduct: () {},
              onScanProduct: () {},
              onEditProduct: (_) {},
              onDeleteProduct: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'Inventory at $size');

      // 3. SalesView
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(useMaterial3: true),
          home: Scaffold(
            backgroundColor: AppColors.backgroundCream,
            body: SalesView(
              products: products,
              sales: sales,
              shopName: 'FitStore Hub',
              onConfirmSale: (items, discount) async => Sale(
                id: 'new',
                number: 102,
                date: DateTime.now(),
                items: items,
                discountPercent: discount,
              ),
              onLoadSamples: () {},
              onClearSales: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'Sales at $size');

      // 4. ReportsView
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(useMaterial3: true),
          home: Scaffold(
            backgroundColor: AppColors.backgroundCream,
            body: ReportsView(
              products: products,
              sales: sales,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final reportsErr = tester.takeException();
      if (reportsErr is FlutterError) {
        fail(
          'Reports at $size:\n${reportsErr.diagnostics.map((d) => d.toString()).join('\n')}',
        );
      }
      expect(reportsErr, isNull, reason: 'Reports at $size');

      // 5. AlertsScreen
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(useMaterial3: true),
          home: AlertsScreen(
            products: products,
            onRestock: (_, _, _, {size}) {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'Alerts at $size');
    }
  });

  testWidgets('ProductFormDialog handles keyboard insets on phone without overflow', (
    WidgetTester tester,
  ) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetViewInsets);

    for (final size in [const Size(360, 800), const Size(412, 915)]) {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      tester.view.viewInsets = FakeViewPadding();

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(useMaterial3: true),
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () {
                    showDialog<void>(
                      context: context,
                      builder: (_) => ProductFormDialog(
                        onSave: (_) {},
                      ),
                    );
                  },
                  child: const Text('Open Form'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Form'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);

      await tester.tap(find.byType(TextFormField).first);
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pumpAndSettle();

      final err = tester.takeException();
      if (err is FlutterError) {
        fail(
          'ProductFormDialog keyboard insets at $size:\n${err.diagnostics.map((d) => d.toString()).join('\n')}',
        );
      }
      expect(
        err,
        isNull,
        reason: 'ProductFormDialog keyboard insets at $size',
      );
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
    }
  });

  testWidgets('Sidebar header handles expanded and collapsed widths cleanly', (
    WidgetTester tester,
  ) async {
    for (final width in [76.0, 120.0, 248.0]) {
      final expanded = width >= 200;
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(useMaterial3: true),
          home: Scaffold(
            body: SizedBox(
              width: width,
              child: Padding(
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
                          const SizedBox(width: 4),
                          IconButton(
                            constraints:
                                const BoxConstraints.tightFor(width: 36, height: 36),
                            padding: EdgeInsets.zero,
                            icon: const Icon(Icons.menu_open_rounded, size: 20),
                            onPressed: () {},
                          ),
                        ],
                      )
                    : Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const StockPilotMark(size: 34, showText: false),
                          const SizedBox(height: 8),
                          IconButton(
                            constraints:
                                const BoxConstraints.tightFor(width: 36, height: 36),
                            padding: EdgeInsets.zero,
                            icon:
                                const Icon(Icons.chevron_right_rounded, size: 20),
                            onPressed: () {},
                          ),
                        ],
                      ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'Sidebar width $width');
    }
  });
}
