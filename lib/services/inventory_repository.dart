import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../main.dart';
import 'demo_data_service.dart';

/// Thrown when a sale asks for more stock than is available.
class InsufficientStockException implements Exception {
  final String message;
  const InsufficientStockException(this.message);

  @override
  String toString() => message;
}

/// All Firestore reads and writes for one shop.
///
/// Data layout (private to each signed-in user):
///   users/{uid}                    -> shop profile + saleCounter
///   users/{uid}/products/{id}      -> one product
///   users/{uid}/sales/{id}         -> one sale (receipt)
class InventoryRepository {
  static FirebaseFirestore get _db => FirebaseFirestore.instance;

  static String get _uid {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw StateError('No signed-in user');
    return user.uid;
  }

  static DocumentReference<Map<String, dynamic>> get _userDoc =>
      _db.collection('users').doc(_uid);

  static CollectionReference<Map<String, dynamic>> get _products =>
      _userDoc.collection('products');

  static CollectionReference<Map<String, dynamic>> get _sales =>
      _userDoc.collection('sales');

  // ---------------------------------------------------------------------------
  // Live streams (the UI updates by itself when data changes)
  // ---------------------------------------------------------------------------

  static Stream<List<Product>> watchProducts() {
    return _products.snapshots().map((snap) {
      final list = <Product>[];
      for (final d in snap.docs) {
        try {
          final data = Map<String, dynamic>.from(d.data());
          data['id'] = d.id;
          list.add(Product.fromJson(data));
        } catch (e) {
          debugPrint('Skipping bad product ${d.id}: $e');
        }
      }
      return list;
    });
  }

  /// Newest sale first.
  static Stream<List<Sale>> watchSales() {
    return _sales.orderBy('number', descending: true).snapshots().map((snap) {
      final list = <Sale>[];
      for (final d in snap.docs) {
        try {
          final data = Map<String, dynamic>.from(d.data());
          data['id'] = d.id;
          list.add(Sale.fromJson(data));
        } catch (e) {
          debugPrint('Skipping bad sale ${d.id}: $e');
        }
      }
      return list;
    });
  }

  // ---------------------------------------------------------------------------
  // Products
  // ---------------------------------------------------------------------------

  /// Checks whether this business already has a product with [barcode].
  /// Strictly scoped to the signed-in user's `users/{uid}/products`.
  static Future<Product?> findByBarcode(String barcode) async {
    final normalized = normalizeBarcode(barcode);
    if (normalized.isEmpty) return null;
    final snap = await _products
        .where('barcode', isEqualTo: normalized)
        .limit(1)
        .get();
    if (snap.docs.isEmpty) return null;
    final doc = snap.docs.first;
    final data = Map<String, dynamic>.from(doc.data());
    data['id'] = doc.id;
    return Product.fromJson(data);
  }

  /// Adds a new product or overwrites an existing one (same id).
  static Future<void> saveProduct(Product p) {
    return _products.doc(p.id).set(p.toJson());
  }

  static Future<void> deleteProduct(String id) {
    return _products.doc(id).delete();
  }

  /// Adds stock safely.
  ///
  /// When [size] is provided for a clothing product with `sizeStock`, a
  /// transaction increments that specific size AND keeps total `quantity`
  /// synchronized with the sum of all sizes.
  /// Legacy products without `sizeStock` continue using atomic increment.
  static Future<void> restock(
    String productId,
    int added,
    DateTime? newExpiry, {
    String? size,
  }) async {
    final docRef = _products.doc(productId);
    final cleanSize = size?.trim() ?? '';
    if (cleanSize.isEmpty) {
      return docRef.update({
        'quantity': FieldValue.increment(added),
        if (newExpiry != null) 'expiryDate': newExpiry.toIso8601String(),
      });
    }

    return _db.runTransaction<void>((tx) async {
      final snap = await tx.get(docRef);
      if (!snap.exists) {
        throw const InsufficientStockException('Product no longer exists.');
      }
      final data = snap.data() ?? const <String, dynamic>{};
      final rawSizes = data['sizeStock'];
      if (rawSizes is Map && rawSizes.isNotEmpty) {
        final updatedSizes = <String, int>{};
        rawSizes.forEach((k, v) {
          final key = k.toString().trim();
          if (key.isNotEmpty) {
            updatedSizes[key] = (v as num?)?.toInt() ?? 0;
          }
        });
        updatedSizes[cleanSize] = (updatedSizes[cleanSize] ?? 0) + added;
        final totalQty =
            updatedSizes.values.fold<int>(0, (total, q) => total + q);
        tx.update(docRef, {
          'sizeStock': updatedSizes,
          'quantity': totalQty,
          if (newExpiry != null) 'expiryDate': newExpiry.toIso8601String(),
        });
      } else {
        tx.update(docRef, {
          'quantity': FieldValue.increment(added),
          if (newExpiry != null) 'expiryDate': newExpiry.toIso8601String(),
        });
      }
    });
  }

  // ---------------------------------------------------------------------------
  // Sales
  // ---------------------------------------------------------------------------

  /// Confirms a sale as ONE Firestore transaction:
  ///  1. read the current stock of every product in the sale,
  ///  2. reject the sale if any product has too little stock,
  ///  3. save the sale and reduce the stock together.
  /// Either everything is saved or nothing is.
  static Future<Sale> recordSale(
    List<SaleItem> items,
    double discountPercent,
  ) {
    final userRef = _userDoc;
    final saleRef = _sales.doc();

    return _db.runTransaction<Sale>((tx) async {
      // ---- 1) READS (all reads must come before any write) ----
      final userSnap = await tx.get(userRef);
      final counter = (userSnap.data()?['saleCounter'] as num?)?.toInt() ?? 0;

      // Group reads by productId so multiple sizes of the same product
      // are read once and deducted together atomically.
      final uniqueIds = items.map((e) => e.productId).toSet();
      final docs = <String, Map<String, dynamic>>{};
      for (final productId in uniqueIds) {
        final snap = await tx.get(_products.doc(productId));
        if (!snap.exists) {
          final missing =
              items.firstWhere((e) => e.productId == productId).name;
          throw InsufficientStockException(
            '"$missing" no longer exists. Remove it from the sale.',
          );
        }
        docs[productId] = Map<String, dynamic>.from(snap.data() ?? const {});
      }

      // Compute pending deductions in memory and validate every line.
      final pendingQty = <String, int>{};
      final pendingSizes = <String, Map<String, int>>{};
      for (final entry in docs.entries) {
        final d = entry.value;
        pendingQty[entry.key] = (d['quantity'] as num?)?.toInt() ?? 0;
        final rawSizes = d['sizeStock'];
        if (rawSizes is Map && rawSizes.isNotEmpty) {
          final parsed = <String, int>{};
          rawSizes.forEach((k, v) {
            final key = k.toString().trim();
            if (key.isNotEmpty) parsed[key] = (v as num?)?.toInt() ?? 0;
          });
          pendingSizes[entry.key] = parsed;
        }
      }

      for (final item in items) {
        final sizes = pendingSizes[item.productId];
        final selSize = item.selectedSize?.trim() ?? '';
        if (sizes != null) {
          if (selSize.isEmpty || !sizes.containsKey(selSize)) {
            throw InsufficientStockException(
              'Please select a valid size for ${item.name}.',
            );
          }
          final available = sizes[selSize] ?? 0;
          if (available < item.quantity) {
            throw InsufficientStockException(
              'Only $available ${item.name} (Size $selSize) in stock. Lower the quantity.',
            );
          }
          sizes[selSize] = available - item.quantity;
          pendingQty[item.productId] =
              sizes.values.fold<int>(0, (total, q) => total + q);
        } else {
          final available = pendingQty[item.productId] ?? 0;
          if (available < item.quantity) {
            throw InsufficientStockException(
              'Only $available ${item.name} in stock. Lower the quantity.',
            );
          }
          pendingQty[item.productId] = available - item.quantity;
        }
      }

      // ---- 2) WRITES ----
      final sale = Sale(
        id: saleRef.id,
        number: counter + 1,
        date: DateTime.now(),
        items: items,
        discountPercent: discountPercent,
      );
      tx.set(saleRef, sale.toJson());
      tx.set(userRef, {'saleCounter': counter + 1}, SetOptions(merge: true));
      for (final productId in uniqueIds) {
        final sizes = pendingSizes[productId];
        if (sizes != null) {
          tx.update(_products.doc(productId), {
            'sizeStock': sizes,
            'quantity': pendingQty[productId]!,
          });
        } else {
          tx.update(_products.doc(productId), {
            'quantity': pendingQty[productId]!,
          });
        }
      }
      return sale;
    });
  }

  /// Saves many sales at once (used by "Load sample sales").
  static Future<void> addSales(List<Sale> sales) async {
    if (sales.isEmpty) return;
    final batch = _db.batch();
    var maxNumber = 0;
    for (final s in sales) {
      batch.set(_sales.doc(s.id), s.toJson());
      if (s.number > maxNumber) maxNumber = s.number;
    }
    batch.set(_userDoc, {'saleCounter': maxNumber}, SetOptions(merge: true));
    await batch.commit();
  }

  /// Deletes the whole sales history (product stock is not changed).
  static Future<void> clearSales() async {
    while (true) {
      final snap = await _sales.limit(400).get();
      if (snap.docs.isEmpty) break;
      final batch = _db.batch();
      for (final d in snap.docs) {
        batch.delete(d.reference);
      }
      await batch.commit();
    }
    await _userDoc.set({'saleCounter': 0}, SetOptions(merge: true));
  }

  // ---------------------------------------------------------------------------
  // One-click demo data (strictly scoped to the currently logged-in business)
  // ---------------------------------------------------------------------------

  /// Checks whether this business already contains demo records generated by
  /// [DemoDataService], reads the current user's live Firestore profile
  /// (`businessType`, `shopName`, `categories`), and adds matching sample
  /// products and sales once.
  /// Never duplicates records and never touches real products or sales.
  static Future<
      ({
        int productsAdded,
        int salesAdded,
        bool alreadyLoaded,
        String businessKindLabel,
      })> loadDemoData() async {
    final existingProductsSnap = await _products.get();
    final hasDemoProducts = existingProductsSnap.docs.any(
      (d) =>
          DemoDataService.isDemoProductId(d.id) ||
          d.data()['isDemo'] == true,
    );
    final existingSalesSnap = await _sales.get();
    final hasDemoSales = existingSalesSnap.docs.any(
      (d) => DemoDataService.isDemoSaleId(d.id) || d.data()['isDemo'] == true,
    );
    if (hasDemoProducts || hasDemoSales) {
      return (
        productsAdded: 0,
        salesAdded: 0,
        alreadyLoaded: true,
        businessKindLabel: '',
      );
    }

    final userSnap = await _userDoc.get();
    final profile = userSnap.data() ?? const <String, dynamic>{};
    final currentCounter = (profile['saleCounter'] as num?)?.toInt() ?? 0;
    final shopName = (profile['shopName'] as String?)?.trim() ?? '';
    final businessType = (profile['businessType'] as String?)?.trim() ?? '';
    final rawCategories = profile['categories'];
    final categories = rawCategories is List
        ? rawCategories.map((e) => e.toString().trim()).where((e) => e.isNotEmpty).toList()
        : const <String>[];

    final kind = DemoDataService.resolveBusinessKind(
      businessType: businessType,
      shopName: shopName,
      categories: categories,
    );

    final uid = _uid;
    final sampleProducts = DemoDataService.buildSampleProducts(
      businessType: businessType,
      shopName: shopName,
      categories: categories,
      kindOverride: kind,
    );
    final sampleSales = DemoDataService.buildSampleSales(
      sampleProducts,
      startNumber: currentCounter,
    );

    final batch = _db.batch();
    for (final p in sampleProducts) {
      final data = p.toJson()
        ..['isDemo'] = true
        ..['businessId'] = uid
        ..['businessKind'] = kind.name;
      batch.set(_products.doc(p.id), data);
    }

    var maxNumber = currentCounter;
    for (final s in sampleSales) {
      final data = s.toJson()
        ..['isDemo'] = true
        ..['businessId'] = uid
        ..['businessKind'] = kind.name;
      batch.set(_sales.doc(s.id), data);
      if (s.number > maxNumber) maxNumber = s.number;
    }

    if (maxNumber > currentCounter) {
      batch.set(_userDoc, {'saleCounter': maxNumber}, SetOptions(merge: true));
    }

    await batch.commit();
    return (
      productsAdded: sampleProducts.length,
      salesAdded: sampleSales.length,
      alreadyLoaded: false,
      businessKindLabel: kind.label,
    );
  }

  /// Removes ONLY products and sales created by [DemoDataService] for the
  /// currently logged-in business. Real products and sales are preserved.
  static Future<({int productsRemoved, int salesRemoved})>
      removeDemoData() async {
    var productsRemoved = 0;
    var salesRemoved = 0;

    final productSnap = await _products.get();
    final demoProductRefs = productSnap.docs
        .where(
          (d) =>
              DemoDataService.isDemoProductId(d.id) ||
              d.data()['isDemo'] == true,
        )
        .map((d) => d.reference)
        .toList();

    for (var i = 0; i < demoProductRefs.length; i += 400) {
      final batch = _db.batch();
      final chunk = demoProductRefs.skip(i).take(400);
      for (final ref in chunk) {
        batch.delete(ref);
      }
      await batch.commit();
      productsRemoved += chunk.length;
    }

    final salesSnap = await _sales.get();
    final demoSaleRefs = salesSnap.docs
        .where(
          (d) =>
              DemoDataService.isDemoSaleId(d.id) || d.data()['isDemo'] == true,
        )
        .map((d) => d.reference)
        .toList();

    for (var i = 0; i < demoSaleRefs.length; i += 400) {
      final batch = _db.batch();
      final chunk = demoSaleRefs.skip(i).take(400);
      for (final ref in chunk) {
        batch.delete(ref);
      }
      await batch.commit();
      salesRemoved += chunk.length;
    }

    return (productsRemoved: productsRemoved, salesRemoved: salesRemoved);
  }
}