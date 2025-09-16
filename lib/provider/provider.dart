import 'package:expense_tracker/DBHelper/DatabaseHelper.dart';
import 'package:expense_tracker/main.dart';
import 'package:expense_tracker/model/model.dart';
import 'package:expense_tracker/utils.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class CategoryProvider with ChangeNotifier {
  List<Category> _categories = [];

  List<Category> get categories => _categories;

  Future<void> loadCategories() async {
    _categories = await DatabaseHelper.getCategories();
    notifyListeners();
  }

  Future<void> addCategory(String name, Color color) async {
    final category = Category(name: name, color: color);
    final id = await DatabaseHelper.insertCategory(category);
    _categories.add(Category(id: id, name: name, color: color));
    notifyListeners();
  }

  Future<void> updateCategory(Category category) async {
    await DatabaseHelper.updateCategory(category);
    final index = _categories.indexWhere((c) => c.id == category.id);
    if (index != -1) {
      _categories[index] = category;
      notifyListeners();
    }
  }

  Future<void> deleteCategory(int id) async {
    await DatabaseHelper.deleteCategory(id);
    _categories.removeWhere((c) => c.id == id);
    notifyListeners();
  }

  Category? getCategoryById(int id) {
    try {
      return _categories.firstWhere((c) => c.id == id);
    } catch (e) {
      return null;
    }
  }
}

class ExpenseProvider with ChangeNotifier {
  List<Expense> _expenses = [];

  List<Expense> get expenses => _expenses;

  Future<void> loadExpenses(String username, String password) async {
    _expenses = await DatabaseHelper.getExpenses(username, password);
    notifyListeners();
  }


  Future<void> deleteExpense(int id, String username, String password) async {
    await DatabaseHelper.deleteExpense(id);
    _expenses.removeWhere((e) => e.id == id);
    await syncExpensesToFirestore(username, password);
    notifyListeners();
  }

  Future<void> addExpense(String title, double amount, DateTime date,
      int categoryId, String username, String password) async {
    final expense = Expense(
      title: title,
      amount: amount,
      date: date,
      categoryId: categoryId,
    );
    final id = await DatabaseHelper.insertExpense(expense, username, password);
    _expenses.add(Expense(
      id: id,
      title: title,
      amount: amount,
      date: date,
      categoryId: categoryId,
    ));
    notifyListeners();
    await syncExpensesToFirestore(username, password);
  }

  Future<void> updateExpense(Expense expense) async {
    await DatabaseHelper.updateExpense(expense);
    final index = _expenses.indexWhere((e) => e.id == expense.id);
    if (index != -1) {
      _expenses[index] = expense;
      notifyListeners();
    }
  }

  // Future<void> deleteExpense(int id) async {
  //   await DatabaseHelper.deleteExpense(id);
  //   _expenses.removeWhere((e) => e.id == id);
  //   notifyListeners();
  // }

  Future<List<Expense>> getExpensesForPeriod(
      DateTime start, DateTime end, String username, String password) async {
    return DatabaseHelper.getExpensesForPeriod(start, end, username, password);
  }

  Future<List<Map<String, dynamic>>> getExpensesByCategory(
      DateTime start, DateTime end, String username, String password) async {
    return DatabaseHelper.getExpensesByCategory(start, end, username, password);
  }

  Future<List<Map<String, dynamic>>> getWeeklyExpenses(
      DateTime start, DateTime end, String username, String password) async {
    return DatabaseHelper.getWeeklyExpenses(start, end, username, password);
  }

  Future<List<Map<String, dynamic>>> getMonthlyExpenses(
      int year, String username, String password) async {
    return DatabaseHelper.getMonthlyExpenses(year, username, password);
  }

}

class ThemeProvider with ChangeNotifier {
  final List<ThemeOption> themeOptions = [
    ThemeOption(
      name: 'Classic',
      backgroundColor: const Color(0xFFF9F9F9),
      accentColor: const Color(0xFFC2B280),
      primaryColor: const Color(0xFF6F4E37),
    ),
    ThemeOption(
      name: 'Monochrome',
      backgroundColor: const Color(0xFFF9F9F9),
      accentColor: const Color(0xFFEEE5DA),
      primaryColor: const Color(0xFF363434),
    ),
    ThemeOption(
      name: 'Forest',
      backgroundColor: const Color(0xFFF9F9F9),
      accentColor: const Color(0xFF313B2F),
      primaryColor: const Color(0xFF313B2F),
    ),
    ThemeOption(
      name: 'Berry',
      backgroundColor: const Color(0xFFF9F9F9),
      accentColor: const Color(0xFF722F37),
      primaryColor: const Color(0xFF722F37),
    ),
  ];

  int _currentThemeIndex = 0;

  ThemeOption get currentTheme => themeOptions[_currentThemeIndex];
  Color get backgroundColor => currentTheme.backgroundColor;
  Color get accentColor => currentTheme.accentColor;
  Color get primaryColor => currentTheme.primaryColor;

  Future<void> loadTheme() async {
    final prefs = await SharedPreferences.getInstance();
    _currentThemeIndex = prefs.getInt('themeIndex') ?? 0;
    notifyListeners();
  }

  Future<void> setTheme(int index) async {
    if (index < 0 || index >= themeOptions.length) return;

    _currentThemeIndex = index;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('themeIndex', index);
    notifyListeners();
  }
}