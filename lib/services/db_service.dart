import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/expense.dart';

class DBService {
  static Future<Database> initDB() async {
    final path = await getDatabasesPath();
    // Gunakan nama database baru 'scanpay_final.db' agar struktur tabel terupdate otomatis
    return openDatabase(
      join(path, 'scanpay_final.db'),
      onCreate: (db, version) {
        return db.execute(
          'CREATE TABLE expenses('
              'id INTEGER PRIMARY KEY AUTOINCREMENT, '
              'amount REAL, '
              'date TEXT, '
              'store TEXT, '
              'category TEXT, '
              'items TEXT' // Pastikan kolom items ada di sini
              ')',
        );
      },
      version: 1,
    );
  }

  // 📥 CREATE: Simpan transaksi baru
  static Future<void> insertExpense(Expense expense) async {
    final db = await initDB();
    await db.insert(
      'expenses',
      expense.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // 📖 READ: Ambil semua data transaksi (Terbaru di atas)
  static Future<List<Expense>> getExpenses() async {
    final db = await initDB();
    final List<Map<String, dynamic>> maps = await db.query('expenses', orderBy: 'id DESC');
    return List.generate(maps.length, (i) => Expense.fromMap(maps[i]));
  }

  // 📝 UPDATE: Ubah data transaksi yang sudah ada
  static Future<int> updateExpense(Expense expense) async {
    final db = await initDB();
    return await db.update(
      'expenses',
      expense.toMap(),
      where: 'id = ?',
      whereArgs: [expense.id],
    );
  }

  // 🗑️ DELETE: Hapus satu transaksi
  static Future<int> deleteExpense(int id) async {
    final db = await initDB();
    return await db.delete(
      'expenses',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // 🧹 DELETE ALL: Kosongkan semua riwayat
  static Future<void> deleteAll() async {
    final db = await initDB();
    await db.delete('expenses');
  }
}