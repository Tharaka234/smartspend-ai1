
import 'package:sqflite/sqflite.dart' hide Transaction;
import 'package:path/path.dart';

import '../models/transaction.dart';

class DatabaseHelper {
  DatabaseHelper._privateConstructor();

  static final DatabaseHelper instance =
  DatabaseHelper._privateConstructor();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;

    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'smart_spend.db');

    return openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE transactions (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        amount REAL NOT NULL,
        date TEXT NOT NULL,
        category TEXT NOT NULL
      )
    ''');
  }

  // INSERT
  Future<void> insertTransaction(Transaction tx) async {
    final db = await database;

    await db.insert(
      'transactions',
      tx.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // READ
  Future<List<Transaction>> getTransactions() async {
    final db = await database;

    final result = await db.query(
      'transactions',
      orderBy: 'date DESC',
    );

    return result
        .map((row) => Transaction.fromMap(row))
        .toList();
  }

  // UPDATE
  Future<void> updateTransaction(Transaction tx) async {
    final db = await database;

    final rows = await db.update(
      'transactions',
      tx.toMap(),
      where: 'id = ?',
      whereArgs: [tx.id],
    );

    if (rows == 0) {
      throw Exception('Transaction not found');
    }
  }

  // DELETE
  Future<void> deleteTransaction(String id) async {
    final db = await database;

    await db.delete(
      'transactions',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // CLEAR ALL
  Future<void> clearTransactions() async {
    final db = await database;
    await db.delete('transactions');
  }
}
