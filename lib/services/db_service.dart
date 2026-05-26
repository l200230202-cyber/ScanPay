import 'dart:async';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../models/expense.dart';

class DBService {
  static Database? _database;

  static Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  static Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'scanpay_database.db');

    return await openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
    );
  }

  // DI SINI KITA BUAT DUA TABEL SEKALIGUS
  static Future<void> _onCreate(Database db, int version) async {
    // 1. Tabel Users untuk Fitur Login
    await db.execute('''
      CREATE TABLE users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        username TEXT UNIQUE,
        password TEXT
      )
    ''');

    // 2. Tabel Expenses untuk Catatan Keuangan
    await db.execute('''
      CREATE TABLE expenses (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        store TEXT,
        amount REAL,
        date TEXT,
        category TEXT,
        items TEXT
      )
    ''');
  }

  // ───────────────────────────────────────────────────────────────────────────
  // FITUR AUTENTIKASI (USER & LOGIN)
  // ───────────────────────────────────────────────────────────────────────────

  // Fungsi Register: Membuat akun baru
  static Future<int> registerUser(String username, String password) async {
    final db = await database;
    try {
      return await db.insert('users', {
        'username': username,
        'password': password, // Untuk skala project ini, simpan plain text dulu aman
      });
    } catch (e) {
      return -1; // Mengembalikan -1 jika username sudah ada (Unique constraint)
    }
  }

  // Fungsi Login: Mencocokkan username dan password
  static Future<bool> loginUser(String username, String password) async {
    final db = await database;
    final List<Map<String, dynamic>> res = await db.query(
      'users',
      where: 'username = ? AND password = ?',
      whereArgs: [username, password],
    );
    return res.isNotEmpty; // Jika baris ditemukan, berarti login sukses (true)
  }

  // ───────────────────────────────────────────────────────────────────────────
  // FITUR EXPENSE (YANG SUDAH ADA SEBELUMNYA)
  // ───────────────────────────────────────────────────────────────────────────
  static Future<int> insertExpense(Expense expense) async {
    final db = await database;
    return await db.insert('expenses', expense.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  static Future<List<Expense>> getExpenses() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query('expenses', orderBy: 'id DESC');
    return List.generate(maps.length, (i) => Expense.fromMap(maps[i]));
  }

  static Future<int> updateExpense(Expense expense) async {
    final db = await database;
    return await db.update('expenses', expense.toMap(), where: 'id = ?', whereArgs: [expense.id]);
  }

  static Future<int> deleteExpense(int id) async {
    final db = await database;
    return await db.delete('expenses', where: 'id = ?', whereArgs: [id]);
  }

  static Future<int> deleteAll() async {
    final db = await database;
    return await db.delete('expenses');
  }
}