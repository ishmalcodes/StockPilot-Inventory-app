import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Result from looking up a scanned barcode or QR code online.
class BarcodeLookupResult {
  final bool found;
  final String barcode;
  final String? name;
  final String? brand;
  final String? category;
  final String? description;
  final String? size;
  final String? imageUrl;
  final String? source;
  final String? errorMessage;

  const BarcodeLookupResult({
    required this.found,
    required this.barcode,
    this.name,
    this.brand,
    this.category,
    this.description,
    this.size,
    this.imageUrl,
    this.source,
    this.errorMessage,
  });

  factory BarcodeLookupResult.notFound(String barcode, {String? errorMessage}) {
    return BarcodeLookupResult(
      found: false,
      barcode: barcode,
      errorMessage: errorMessage,
    );
  }
}

/// Looks up scanned barcodes and QR codes in free public product databases:
/// 1) Open Food Facts API v2 (supplements, nutrition, drinks, groceries)
/// 2) Open Products Facts & Open Beauty Facts (same schema, general/personal care)
/// 3) UPCitemdb Explorer API on mobile (!kIsWeb, because UPCitemdb blocks browser CORS)
class BarcodeLookupService {
  static const Duration _timeout = Duration(seconds: 7);

  static Map<String, String> get _headers => {
        'Accept': 'application/json',
        if (!kIsWeb) 'User-Agent': 'StockPilot/1.0 (Inventory App)',
      };

  /// Looks up [rawCode] and tries to match returned categories to [availableCategories].
  static Future<BarcodeLookupResult> lookup(
    String rawCode, {
    required List<String> availableCategories,
  }) async {
    final trimmed = rawCode.trim();
    if (trimmed.isEmpty) {
      return BarcodeLookupResult.notFound(trimmed);
    }

    // Check if QR code carries structured JSON payload (e.g. {"name":..., "barcode":...}).
    final jsonQr = _tryParseJsonQr(trimmed, availableCategories);
    if (jsonQr != null) return jsonQr;

    final lookupCode = extractLookupBarcode(trimmed);
    var hadNetworkError = false;

    if (lookupCode != null) {
      const openFactsHosts = [
        ('Open Food Facts', 'world.openfoodfacts.org'),
        ('Open Products Facts', 'world.openproductsfacts.org'),
        ('Open Beauty Facts', 'world.openbeautyfacts.org'),
      ];

      for (final (sourceName, host) in openFactsHosts) {
        try {
          final result = await _queryOpenFacts(
            host: host,
            sourceName: sourceName,
            barcode: trimmed,
            lookupCode: lookupCode,
            availableCategories: availableCategories,
          );
          if (result != null) return result;
        } catch (e) {
          hadNetworkError = true;
          debugPrint('$sourceName lookup error: $e');
        }
      }

      // UPCitemdb free Explorer tier does not send CORS headers for browsers.
      if (!kIsWeb) {
        try {
          final result = await _queryUpcItemDb(
            barcode: trimmed,
            lookupCode: lookupCode,
            availableCategories: availableCategories,
          );
          if (result != null) return result;
        } catch (e) {
          hadNetworkError = true;
          debugPrint('UPCitemdb lookup error: $e');
        }
      }
    }

    return BarcodeLookupResult.notFound(
      trimmed,
      errorMessage: hadNetworkError
          ? 'Could not reach the product database. Check your internet connection or enter details manually.'
          : null,
    );
  }

  /// Extracts a numeric EAN/UPC/GTIN code from plain barcodes or QR URLs.
  static String? extractLookupBarcode(String raw) {
    final digitsOnly = raw.trim();
    if (RegExp(r'^\d{8,14}$').hasMatch(digitsOnly)) {
      return digitsOnly;
    }
    final match = RegExp(r'(?<!\d)(\d{8,14})(?!\d)').firstMatch(digitsOnly);
    return match?.group(1);
  }

  static BarcodeLookupResult? _tryParseJsonQr(
    String raw,
    List<String> availableCategories,
  ) {
    if (!raw.startsWith('{') || !raw.endsWith('}')) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      final name = _clean(decoded['name']?.toString());
      final brand = _clean(decoded['brand']?.toString());
      final barcode =
          _clean(decoded['barcode']?.toString()) ?? raw;
      final description = _clean(decoded['description']?.toString());
      final size = _clean(decoded['size']?.toString());
      final catRaw = _clean(decoded['category']?.toString());
      if (name == null && brand == null) return null;
      return BarcodeLookupResult(
        found: true,
        barcode: barcode,
        name: name,
        brand: brand,
        category: _matchCategory([?catRaw], availableCategories),
        description: description,
        size: size,
        imageUrl: _clean(decoded['imageUrl']?.toString()),
        source: 'QR Code',
      );
    } catch (_) {
      return null;
    }
  }

  static Future<BarcodeLookupResult?> _queryOpenFacts({
    required String host,
    required String sourceName,
    required String barcode,
    required String lookupCode,
    required List<String> availableCategories,
  }) async {
    final uri = Uri.https(host, '/api/v2/product/$lookupCode.json', {
      'fields':
          'product_name,product_name_en,brands,categories,categories_tags,quantity,generic_name,generic_name_en,ingredients_text,image_front_url,image_url',
    });
    final res = await http.get(uri, headers: _headers).timeout(_timeout);
    if (res.statusCode == 404) return null;
    if (res.statusCode != 200) {
      throw Exception('HTTP ${res.statusCode}');
    }
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    if ((data['status'] as num?)?.toInt() != 1) return null;
    final p = data['product'];
    if (p is! Map<String, dynamic>) return null;

    final name = _clean(p['product_name_en']?.toString()) ??
        _clean(p['product_name']?.toString());
    final rawBrands = _clean(p['brands']?.toString());
    final brand = rawBrands?.split(',').first.trim();
    final size = _clean(p['quantity']?.toString());
    final description = _clean(p['generic_name_en']?.toString()) ??
        _clean(p['generic_name']?.toString()) ??
        _truncate(_clean(p['ingredients_text']?.toString()), 180);
    final imageUrl = _clean(p['image_front_url']?.toString()) ??
        _clean(p['image_url']?.toString());

    if (name == null && (brand == null || brand.isEmpty)) return null;

    final categoryHints = <String>[
      if (p['categories'] != null) p['categories'].toString(),
      if (p['categories_tags'] is List)
        ...(p['categories_tags'] as List).map((e) => e.toString()),
      ?name,
    ];

    return BarcodeLookupResult(
      found: true,
      barcode: barcode,
      name: name,
      brand: brand,
      category: _matchCategory(categoryHints, availableCategories),
      description: description,
      size: size,
      imageUrl: imageUrl,
      source: sourceName,
    );
  }

  static Future<BarcodeLookupResult?> _queryUpcItemDb({
    required String barcode,
    required String lookupCode,
    required List<String> availableCategories,
  }) async {
    final uri = Uri.https('api.upcitemdb.com', '/prod/v1/lookup', {
      'upc': lookupCode,
    });
    final res = await http.get(uri, headers: _headers).timeout(_timeout);
    if (res.statusCode == 404 || res.statusCode == 400) return null;
    if (res.statusCode != 200) {
      throw Exception('HTTP ${res.statusCode}');
    }
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    final items = data['items'];
    if (items is! List || items.isEmpty) return null;
    final item = items.first;
    if (item is! Map<String, dynamic>) return null;

    final name = _clean(item['title']?.toString());
    final brand = _clean(item['brand']?.toString());
    final description = _truncate(_clean(item['description']?.toString()), 180);
    final size = _clean(item['size']?.toString()) ??
        _clean(item['weight']?.toString());
    String? imageUrl;
    if (item['images'] is List && (item['images'] as List).isNotEmpty) {
      imageUrl = _clean((item['images'] as List).first?.toString());
    }
    if (name == null && brand == null) return null;

    final categoryHints = <String>[
      if (item['category'] != null) item['category'].toString(),
      ?name,
    ];

    return BarcodeLookupResult(
      found: true,
      barcode: barcode,
      name: name,
      brand: brand,
      category: _matchCategory(categoryHints, availableCategories),
      description: description,
      size: size,
      imageUrl: imageUrl,
      source: 'UPCitemdb',
    );
  }

  /// Matches API category hints to one of the active business's categories.
  static String? _matchCategory(
    List<String> hints,
    List<String> availableCategories,
  ) {
    if (availableCategories.isEmpty || hints.isEmpty) return null;
    final haystack = hints.join(' ').toLowerCase();

    // 1. Direct match against business category names/words
    for (final cat in availableCategories) {
      final words = cat
          .toLowerCase()
          .split(RegExp(r'[^a-z0-9]+'))
          .where((w) => w.length >= 3);
      for (final w in words) {
        if (haystack.contains(w)) return cat;
      }
    }

    // 2. Domain-specific keyword mappings
    const keywordBuckets = <String, List<String>>{
      'protein': ['protein', 'whey', 'casein', 'gainer', 'isolate'],
      'creatine': ['creatine'],
      'pre-workout': ['pre-workout', 'preworkout', 'caffeine', 'energy drink'],
      'vitamin': ['vitamin', 'supplement', 'electrolyte', 'omega', 'mineral', 'capsule', 'tablet'],
      'shaker': ['shaker', 'bottle', 'flask', 'tumbler'],
      'beverage': ['beverage', 'drink', 'soda', 'juice', 'water', 'coffee', 'tea'],
      'snack': ['snack', 'chocolate', 'candy', 'biscuit', 'chip', 'bar'],
      'dairy': ['dairy', 'milk', 'cheese', 'yogurt', 'bread', 'bakery'],
      'electron': ['electronic', 'charger', 'cable', 'headphone', 'earbud', 'mouse', 'keyboard', 'usb'],
      'medicine': ['medicine', 'pain', 'tablet', 'syrup', 'first aid', 'bandage'],
    };

    for (final entry in keywordBuckets.entries) {
      final hit = entry.value.any((kw) => haystack.contains(kw));
      if (!hit) continue;
      for (final cat in availableCategories) {
        if (cat.toLowerCase().contains(entry.key)) return cat;
      }
    }
    return null;
  }

  static String? _clean(String? s) {
    if (s == null) return null;
    final t = s.trim();
    return t.isEmpty ? null : t;
  }

  static String? _truncate(String? s, int maxLen) {
    if (s == null) return null;
    if (s.length <= maxLen) return s;
    return '${s.substring(0, maxLen).trimRight()}...';
  }
}
