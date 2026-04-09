import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/expense.dart';

class DBService {
  static Database? _db;

  static Future<Database> get db async {
    if (_db != null) return _db!;
    _db = await initDB();
    return _db!;
  }

  static Future<Database> initDB() async {
    final pathDb = join(await getDatabasesPath(), 'scanpay.db');
    return await openDatabase(
      pathDb,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE expenses(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            amount REAL,
            date TEXT,
            store TEXT,
            items TEXT
          )
        ''');
      },
    );
  }

  static Future<void> insertExpense(Expense e) async {
    final database = await db;
    await database.insert('expenses', e.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  static Future<List<Expense>> getExpenses() async {
    final database = await db;
    final data = await database.query('expenses', orderBy: 'id DESC');
    return data.map((e) => Expense.fromMap(e)).toList();
  }

  static Future<void> deleteAll() async {
    final database = await db;
    await database.delete('expenses');
  }
}