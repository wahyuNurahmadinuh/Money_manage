import 'package:expense_tracker/model/model.dart';
import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  static Database? _database;

  static Future<void> initializeDatabase() async {
    if (_database != null) return;
    await _getDatabase();
  }


  static Future<Database> _getDatabase() async {
    if (_database != null) return _database!;

    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'expense_tracker.db');

    _database = await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
        CREATE TABLE categories(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          name TEXT,
          color INTEGER
        )
      ''');

        await db.execute('''
        CREATE TABLE expenses(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          title TEXT,
          amount REAL,
          date TEXT,
          categoryId INTEGER,
          username TEXT,
          password TEXT,
          FOREIGN KEY (categoryId) REFERENCES categories (id)
        )
      ''');

        await db.execute('''
        CREATE TABLE users(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          username TEXT UNIQUE,
          password TEXT
        )
      ''');

        await db.insert('categories', {'name': 'Food', 'color': Colors.red.value});
        await db.insert('categories', {'name': 'Transport', 'color': Colors.blue.value});
        await db.insert('categories', {'name': 'Entertainment', 'color': Colors.green.value});
      },
    );

    return _database!;
  }


  static Future<List<Category>> getCategories() async {
    final db = await _getDatabase();
    final List<Map<String, dynamic>> maps = await db.query('categories');
    return List.generate(maps.length, (i) => Category.fromMap(maps[i]));
  }

  static Future<int> insertCategory(Category category) async {
    final db = await _getDatabase();
    return db.insert('categories', category.toMap());
  }

  static Future<int> updateCategory(Category category) async {
    final db = await _getDatabase();
    return db.update(
      'categories',
      category.toMap(),
      where: 'id = ?',
      whereArgs: [category.id],
    );
  }

  static Future<int> deleteCategory(int id) async {
    final db = await _getDatabase();
    return db.delete(
      'categories',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  static Future<List<Expense>> getExpenses(String username, String password) async {
    final db = await _getDatabase();
    final maps = await db.query(
      'expenses',
      where: 'username = ? AND password = ?',
      whereArgs: [username, password],
      orderBy: 'date DESC',
    );
    return List.generate(maps.length, (i) => Expense.fromMap(maps[i]));
  }


  static Future<int> insertExpense(Expense expense, String username, String password) async {
    final db = await _getDatabase();
    return db.insert('expenses', {
      ...expense.toMap(),
      'username': username,
      'password': password,
    });
  }


  static Future<int> updateExpense(Expense expense) async {
    final db = await _getDatabase();
    return db.update(
      'expenses',
      expense.toMap(),
      where: 'id = ?',
      whereArgs: [expense.id],
    );
  }

  static Future<int> deleteExpense(int id) async {
    final db = await _getDatabase();
    return db.delete(
      'expenses',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  static Future<List<Expense>> getExpensesForPeriod(
      DateTime start, DateTime end, String username, String password) async {
    final db = await _getDatabase();
    final List<Map<String, dynamic>> maps = await db.query(
      'expenses',
      where: 'date BETWEEN ? AND ? AND username = ? AND password = ?',
      whereArgs: [start.toIso8601String(), end.toIso8601String(), username, password],
      orderBy: 'date DESC',
    );
    return List.generate(maps.length, (i) => Expense.fromMap(maps[i]));
  }

  static Future<List<Map<String, dynamic>>> getExpensesByCategory(
      DateTime start, DateTime end, String username, String password) async {
    final db = await _getDatabase();
    final result = await db.rawQuery('''
    SELECT c.id, c.name, c.color, SUM(e.amount) as totalAmount
    FROM expenses e
    JOIN categories c ON e.categoryId = c.id
    WHERE e.date BETWEEN ? AND ?
      AND e.username = ?
      AND e.password = ?
    GROUP BY e.categoryId
    ORDER BY totalAmount DESC
  ''', [start.toIso8601String(), end.toIso8601String(), username, password]);

    return result;
  }

  static Future<List<Map<String, dynamic>>> getWeeklyExpenses(
      DateTime start, DateTime end, String username, String password) async {
    final db = await _getDatabase();
    final result = await db.rawQuery('''
    SELECT strftime('%Y-%m-%d', date) as day, SUM(amount) as totalAmount
    FROM expenses
    WHERE date BETWEEN ? AND ?
      AND username = ?
      AND password = ?
    GROUP BY day
    ORDER BY day
  ''', [start.toIso8601String(), end.toIso8601String(), username, password]);
    return result;
  }


  static Future<List<Map<String, dynamic>>> getMonthlyExpenses(
      int year, String username, String password) async {
    final db = await _getDatabase();
    final result = await db.rawQuery('''
    SELECT strftime('%m', date) as month, SUM(amount) as totalAmount
    FROM expenses
    WHERE strftime('%Y', date) = ?
      AND username = ?
      AND password = ?
    GROUP BY month
    ORDER BY month
  ''', [year.toString(), username, password]);

    return result;
  }


  static Future<void> insertLocalUser(String username, String password) async {
    final db = await _getDatabase();
    await db.insert(
      'users',
      {'username': username, 'password': password},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  static Future<bool> isUsernameTaken(String username) async {
    final db = await _getDatabase();
    final result = await db.query('users', where: 'username = ?', whereArgs: [username]);
    return result.isNotEmpty;
  }

}