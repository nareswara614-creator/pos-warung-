import 'package:drift/drift.dart';
import '../../db/app_database.dart';

class AiVisionService {
  final AppDatabase? db;
  final String? apiKey;
  final Uri? visionEndpoint;

  const AiVisionService({
    this.db,
    this.apiKey,
    this.visionEndpoint,
  });

  Future<Product?> findProductByBarcode(String barcode, {String storeId = 'store_01'}) async {
    if (db == null) return null;
    final clean = barcode.trim();
    if (clean.isEmpty) return null;

    final matches = await (db!.select(db!.products)
          ..where((p) => p.storeId.equals(storeId) & p.barcode.equals(clean))
          ..limit(1))
        .get();
    return matches.isNotEmpty ? matches.first : null;
  }
}
