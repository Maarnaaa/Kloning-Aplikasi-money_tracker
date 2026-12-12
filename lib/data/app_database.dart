import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

// File ini digenerate otomatis oleh build_runner.
// Jalankan: flutter pub run build_runner build --delete-conflicting-outputs
part 'app_database.g.dart';

/// Tabel Kategori
class Categories extends Table {
  IntColumn get id => integer().autoIncrement()();

  TextColumn get name => text()();

  /// 'income' (pemasukan) atau 'expense' (pengeluaran)
  TextColumn get type => text()();
}

/// Tabel Transaksi
class Transactions extends Table {
  IntColumn get id => integer().autoIncrement()();

  IntColumn get categoryId => integer().references(Categories, #id)();

  TextColumn get description => text()();

  RealColumn get amount => real()();

  DateTimeColumn get date => dateTime()();
}

@DriftDatabase(tables: [Categories, Transactions])
class AppDatabase extends _$AppDatabase {
  AppDatabase._internal() : super(_openConnection());

  /// Satu instance global untuk dipakai semua halaman:
  /// `AppDatabase.instance`
  static final AppDatabase instance = AppDatabase._internal();

  @override
  int get schemaVersion => 1;

  // ---------------- CRUD Kategori ----------------

  Stream<List<Category>> watchCategories() => select(categories).watch();

  Future<List<Category>> getAllCategories() => select(categories).get();

  Future<int> insertCategory(CategoriesCompanion data) =>
      into(categories).insert(data);

  Future<bool> updateCategory(Category item) =>
      (update(categories)..where((c) => c.id.equals(item.id))).replace(item);

  Future<int> deleteCategory(int id) =>
      (delete(categories)..where((c) => c.id.equals(id))).go();

  // ---------------- CRUD Transaksi ----------------

  Stream<List<Transaction>> watchTransactions() => (select(transactions)
        ..orderBy(
          [(t) => OrderingTerm(expression: t.date, mode: OrderingMode.desc)],
        ))
      .watch();

  Future<List<Transaction>> getAllTransactions() => select(transactions).get();

  Future<int> insertTransaction(TransactionsCompanion data) =>
      into(transactions).insert(data);

  Future<bool> updateTransaction(Transaction item) =>
      (update(transactions)..where((t) => t.id.equals(item.id))).replace(item);

  Future<int> deleteTransaction(int id) =>
      (delete(transactions)..where((t) => t.id.equals(id))).go();
}

/// Koneksi ke file SQLite di folder dokumen aplikasi.
LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File(p.join(dir.path, 'money_tracker.db'));
    return NativeDatabase(file);
  });
}
