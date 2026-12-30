import 'package:flutter_test/flutter_test.dart';
import 'package:smart_inventory_app/main.dart';
import 'package:smart_inventory_app/services/barcode_lookup_service.dart';

void main() {
  test('Product.fromJson loads legacy documents without barcode fields', () {
    final p = Product.fromJson({
      'id': 'p-1',
      'name': 'Whey Protein 2kg',
      'brand': 'Optimum Nutrition',
      'category': 'Protein',
      'price': 22000,
      'quantity': 10,
    });

    expect(p.barcode, isNull);
    expect(p.description, isNull);
    expect(p.imageUrl, isNull);
    expect(p.name, 'Whey Protein 2kg');
  });

  test('Product toJson/fromJson preserves barcode, description, and imageUrl', () {
    final p = Product(
      id: 'p-2',
      name: 'Creatine 300g',
      brand: 'MyProtein',
      category: 'Creatine',
      barcode: ' 748927058017 ',
      description: 'Micronized creatine monohydrate',
      imageUrl: 'https://example.com/creatine.jpg',
      price: 6500,
      quantity: 8,
    );

    final json = p.toJson();
    expect(json['barcode'], '748927058017');
    final decoded = Product.fromJson(json);
    expect(decoded.barcode, '748927058017');
    expect(decoded.description, 'Micronized creatine monohydrate');
    expect(decoded.imageUrl, 'https://example.com/creatine.jpg');
  });

  test('extractLookupBarcode handles plain barcodes and QR URLs', () {
    expect(
      BarcodeLookupService.extractLookupBarcode('748927058017'),
      '748927058017',
    );
    expect(
      BarcodeLookupService.extractLookupBarcode(
        'https://shop.example.com/item?gtin=3017620422003',
      ),
      '3017620422003',
    );
    expect(
      BarcodeLookupService.extractLookupBarcode('CUSTOM-INTERNAL-SKU'),
      isNull,
    );
  });

  test('BarcodeLookupService parses structured QR JSON payload', () async {
    final result = await BarcodeLookupService.lookup(
      '{"name":"Protein Shaker","brand":"BlenderBottle","barcode":"084728000012","category":"Shakers","size":"700ml"}',
      availableCategories: ['Protein', 'Shakers & Bottles'],
    );

    expect(result.found, isTrue);
    expect(result.name, 'Protein Shaker');
    expect(result.brand, 'BlenderBottle');
    expect(result.barcode, '084728000012');
    expect(result.category, 'Shakers & Bottles');
    expect(result.size, '700ml');
    expect(result.source, 'QR Code');
  });
}
