import 'package:drift/drift.dart';

import 'connection.dart';

export 'package:drift/drift.dart' show Value, OrderingTerm;

part 'app_database.g.dart';

enum UserRole { owner, cashier }

enum PaymentMethod { cash, qris, transfer, hutang }

// Catatan desain:
// Semua primary key bertipe TEXT (String) supaya data dari beberapa
// perangkat/cabang bisa digabung lewat backup .json tanpa bentrok ID.
// Kolom tanpa default = wajib diisi langsung saat Companion.insert(...);
// kolom dengan default/nullable diisi lewat Value(...).

class Products extends Table {
  TextColumn get id => text()();
  TextColumn get storeId => text()();
  TextColumn get sku => text()();
  TextColumn get barcode => text().nullable()();
  TextColumn get name => text()();
  IntColumn get baseStock => integer().withDefault(const Constant(0))();
  IntColumn get hppPerBaseUnit => integer()();
  IntColumn get sellPricePerBaseUnit => integer()();
  BoolColumn get isBundle => boolean().withDefault(const Constant(false))();
  BoolColumn get isSynced => boolean().withDefault(const Constant(false))();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class ProductUnits extends Table {
  TextColumn get id => text()();
  TextColumn get productId =>
      text().references(Products, #id, onDelete: KeyAction.cascade)();
  TextColumn get unitName => text()();
  IntColumn get multiplierToBase => integer()();
  IntColumn get sellPrice => integer()();
  TextColumn get barcode => text().nullable()();
  BoolColumn get isSynced => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

class ProductBundles extends Table {
  TextColumn get id => text()();
  TextColumn get bundleProductId =>
      text().references(Products, #id, onDelete: KeyAction.cascade)();
  TextColumn get componentProductId =>
      text().references(Products, #id, onDelete: KeyAction.cascade)();
  IntColumn get componentBaseQty => integer()();
  BoolColumn get isSynced => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

class Customers extends Table {
  TextColumn get id => text()();
  TextColumn get storeId => text()();
  TextColumn get name => text()();
  TextColumn get whatsappNumber => text().nullable()();
  IntColumn get debtBalance => integer().withDefault(const Constant(0))();
  IntColumn get loyaltyPoints => integer().withDefault(const Constant(0))();
  BoolColumn get isSynced => boolean().withDefault(const Constant(false))();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class Vouchers extends Table {
  TextColumn get id => text()();
  TextColumn get storeId => text()();
  TextColumn get code => text().unique()();
  TextColumn get title => text()();
  IntColumn get discountAmount => integer()();
  IntColumn get minPurchase => integer().withDefault(const Constant(0))();
  IntColumn get pointsCost => integer().withDefault(const Constant(0))();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  BoolColumn get isSynced => boolean().withDefault(const Constant(false))();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class Shifts extends Table {
  TextColumn get id => text()();
  TextColumn get storeId => text()();
  TextColumn get cashierId => text()();
  TextColumn get cashierName => text()();
  IntColumn get openingCash => integer()();
  IntColumn get expectedCash => integer().withDefault(const Constant(0))();
  IntColumn get actualCash => integer().nullable()();
  IntColumn get cashVariance => integer().nullable()();
  BoolColumn get isSynced => boolean().withDefault(const Constant(false))();
  DateTimeColumn get openedAt => dateTime()();
  DateTimeColumn get closedAt => dateTime().nullable()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class Transactions extends Table {
  TextColumn get id => text()();
  TextColumn get storeId => text()();
  TextColumn get shiftId => text()();
  TextColumn get cashierId => text()();
  TextColumn get customerId => text().nullable()();
  IntColumn get paymentMethod => intEnum<PaymentMethod>()();
  IntColumn get subtotal => integer()();
  IntColumn get discountAmount => integer().withDefault(const Constant(0))();
  IntColumn get totalAmount => integer()();
  IntColumn get paidAmount => integer()();
  IntColumn get changeAmount => integer().withDefault(const Constant(0))();
  IntColumn get pointsEarned => integer().withDefault(const Constant(0))();
  IntColumn get pointsRedeemed => integer().withDefault(const Constant(0))();
  BoolColumn get isSynced => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class TransactionItems extends Table {
  TextColumn get id => text()();
  TextColumn get transactionId =>
      text().references(Transactions, #id, onDelete: KeyAction.cascade)();
  TextColumn get productId => text()();
  TextColumn get productName => text()();
  TextColumn get unitName => text()();
  IntColumn get unitQty => integer()();
  IntColumn get multiplierToBase => integer()();
  IntColumn get unitSellPrice => integer()();
  IntColumn get lineTotal => integer()();
  BoolColumn get isSynced => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

class AuditLogs extends Table {
  TextColumn get id => text()();
  TextColumn get storeId => text()();
  TextColumn get actorId => text()();
  TextColumn get actorName => text()();
  TextColumn get actionType => text()();
  TextColumn get description => text()();
  BoolColumn get isSynced => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

@DriftDatabase(tables: [
  Products,
  ProductUnits,
  ProductBundles,
  Customers,
  Vouchers,
  Shifts,
  Transactions,
  TransactionItems,
  AuditLogs,
])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
      : super(executor ?? openAppConnection());

  @override
  int get schemaVersion => 1;
}
