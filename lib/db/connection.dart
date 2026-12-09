import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Membuka database SQLite lokal (offline) di folder dokumen aplikasi.
/// Dibuka secara lazy supaya aman dipanggil dari initializer field.
QueryExecutor openAppConnection() {
  return LazyDatabase(() async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File(p.join(dir.path, 'pos_warung.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}
