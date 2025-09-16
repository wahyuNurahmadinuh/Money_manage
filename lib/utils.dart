import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:expense_tracker/DBHelper/DatabaseHelper.dart';
import 'package:expense_tracker/model/model.dart';
import 'package:flutter/material.dart';


Future<void> syncExpensesToFirestore(String username, String password) async {
  final connectivityResult = await Connectivity().checkConnectivity();
  if (connectivityResult == ConnectivityResult.none) return;

  final firestore = FirebaseFirestore.instance;
  final localExpenses = await DatabaseHelper.getExpenses(username, password);
  final localCategories = await DatabaseHelper.getCategories();

  final query = await firestore
      .collection('money_manage')
      .where('username', isEqualTo: username)
      .where('password', isEqualTo: password)
      .get();

  if (localExpenses.isEmpty) {
    if (query.docs.isNotEmpty) {
      final data = query.docs.first.data();
      final titles = List<String>.from(data['title'] ?? []);
      final amounts = List<num>.from(data['amount'] ?? []);
      final categories = List<String>.from(data['categoryName'] ?? []);
      final dateList = List<Timestamp>.from(data['date'] ?? []);
      final color = data['categoryColor'] ?? 0;

      for (int i = 0; i < titles.length; i++) {
        final existingCategory = localCategories.firstWhere(
              (c) => c.name == categories[i],
          orElse: () => Category(name: categories[i], color: Color(color)),
        );

        int categoryId = existingCategory.id ?? await DatabaseHelper.insertCategory(existingCategory);

        await DatabaseHelper.insertExpense(
          Expense(
            title: titles[i],
            amount: amounts[i].toDouble(),
            date: dateList[i].toDate(),
            categoryId: categoryId,
          ),
          username,
          password,
        );
      }
    }

    return;
  }

  List<String> titles = [];
  List<double> amounts = [];
  List<String> categoryNames = [];
  List<Timestamp> dateList = [];
  int categoryColor = 0;

  for (var e in localExpenses) {
    final cat = localCategories.firstWhere(
          (c) => c.id == e.categoryId,
      orElse: () => Category(name: "Unknown", color: Colors.grey),
    );
    titles.add(e.title);
    amounts.add(e.amount);
    categoryNames.add(cat.name);
    dateList.add(Timestamp.fromDate(e.date));
    categoryColor = cat.color.value;
  }

  final newData = {
    'username': username,
    'password': password,
    'title': titles,
    'amount': amounts,
    'categoryName': categoryNames,
    'date': dateList,
    'categoryColor': categoryColor,
  };

  if (query.docs.isNotEmpty) {
    final docRef = query.docs.first.reference;
    final oldData = query.docs.first.data();

    if (oldData['title'] != titles ||
        oldData['amount'] != amounts ||
        oldData['categoryName'] != categoryNames ||
        oldData['date'] != dateList) {
      await docRef.set(newData);
    }
  } else {
    await firestore.collection('money_manage').add(newData);
  }
}
