import 'app_database.dart';

class SampleWarungSeeder {
  static Future<void> seedIfEmpty(AppDatabase db, {String storeId = 'store_01'}) async {
    final existing = await (db.select(db.products)
          ..where((p) => p.storeId.equals(storeId)))
        .get();
    if (existing.isNotEmpty) return;

    await db.batch((b) {
      b.insertAll(db.products, [
        ProductsCompanion.insert(
          storeId: Value(storeId),
          sku: const Value('BRG-001'),
          barcode: const Value('8998866200318'),
          name: 'Indomie Goreng Original',
          category: const Value('Mie Instan'),
          basePrice: const Value(3500),
          costPrice: const Value(2900),
          hppPerBaseUnit: const Value(2900),
          sellPricePerBaseUnit: const Value(3500),
          baseStock: const Value(120),
        ),
        ProductsCompanion.insert(
          storeId: Value(storeId),
          sku: const Value('BRG-002'),
          barcode: const Value('8992761136017'),
          name: 'Aqua Botol 600ml',
          category: const Value('Minuman'),
          basePrice: const Value(4000),
          costPrice: const Value(2800),
          hppPerBaseUnit: const Value(2800),
          sellPricePerBaseUnit: const Value(4000),
          baseStock: const Value(72),
        ),
        ProductsCompanion.insert(
          storeId: Value(storeId),
          sku: const Value('BRG-003'),
          barcode: const Value('8996001301210'),
          name: 'Kopi Kapal Api Special 165g',
          category: const Value('Kopi & Teh'),
          basePrice: const Value(16500),
          costPrice: const Value(14500),
          hppPerBaseUnit: const Value(14500),
          sellPricePerBaseUnit: const Value(16500),
          baseStock: const Value(30),
        ),
        ProductsCompanion.insert(
          storeId: Value(storeId),
          sku: const Value('BRG-004'),
          barcode: const Value('8993175534215'),
          name: 'Gula Pasir Gulaku 1kg',
          category: const Value('Sembako'),
          basePrice: const Value(18000),
          costPrice: const Value(16200),
          hppPerBaseUnit: const Value(16200),
          sellPricePerBaseUnit: const Value(18000),
          baseStock: const Value(45),
        ),
        ProductsCompanion.insert(
          storeId: Value(storeId),
          sku: const Value('BRG-005'),
          barcode: const Value('8992753101108'),
          name: 'Minyak Goreng Bimoli 1L',
          category: const Value('Sembako'),
          basePrice: const Value(19500),
          costPrice: const Value(17500),
          hppPerBaseUnit: const Value(17500),
          sellPricePerBaseUnit: const Value(19500),
          baseStock: const Value(36),
        ),
      ]);

      b.insertAll(db.customers, [
        CustomersCompanion.insert(
          storeId: Value(storeId),
          name: 'Pelanggan Umum',
          phone: const Value('-'),
        ),
        CustomersCompanion.insert(
          storeId: Value(storeId),
          name: 'Bu Siti (Warung Sebelah)',
          phone: const Value('081234567890'),
          whatsappNumber: const Value('6281234567890'),
          debtBalance: const Value(25000),
          loyaltyPoints: const Value(15),
        ),
      ]);
    });

    await db.into(db.shifts).insert(
          ShiftsCompanion.insert(
            storeId: Value(storeId),
            cashierId: const Value('kasir_01'),
            cashierName: 'Kasir Pagi',
            openingCash: const Value(200000),
            expectedCash: const Value(200000),
          ),
        );
  }
}
