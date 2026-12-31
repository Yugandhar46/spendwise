import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

// ---------- Categories ----------
enum Category {
  food('Food', Icons.restaurant, Colors.orange),
  travel('Travel', Icons.directions_car, Colors.blue),
  bills('Bills', Icons.receipt_long, Colors.red),
  shopping('Shopping', Icons.shopping_bag, Colors.purple),
  other('Other', Icons.category, Colors.grey);

  final String label;
  final IconData icon;
  final Color color;

  const Category(this.label, this.icon, this.color);
}

// ---------- Data model: what one expense looks like ----------
class Expense {
  final String id; // the Firestore document id ('' before it is saved)
  final String title;
  final double amount;
  final Category category;
  final DateTime date;

  Expense({
    this.id = '',
    required this.title,
    required this.amount,
    required this.category,
    required this.date,
  });

  // Turn a Firestore document into an Expense
  factory Expense.fromDoc(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    return Expense(
      id: doc.id,
      title: (data['title'] ?? '') as String,
      amount: ((data['amount'] ?? 0) as num).toDouble(),
      category: Category.values.firstWhere(
        (c) => c.name == data['category'],
        orElse: () => Category.other,
      ),
      date: (data['date'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  // Turn an Expense into data Firestore can store
  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'amount': amount,
      'category': category.name,
      'date': Timestamp.fromDate(date),
    };
  }
}

// ---------- Helpers ----------
const List<String> _monthsShort = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

const List<String> _monthsLong = [
  'January', 'February', 'March', 'April', 'May', 'June',
  'July', 'August', 'September', 'October', 'November', 'December',
];

// "Jan"
String monthShort(DateTime d) => _monthsShort[d.month - 1];

// "January 2027"
String monthLabel(DateTime d) => '${_monthsLong[d.month - 1]} ${d.year}';

// "27 Dec 2026"
String formatDate(DateTime d) {
  return '${d.day} ${_monthsShort[d.month - 1]} ${d.year}';
}

// "₹80.00"
String money(double value) => '₹${value.toStringAsFixed(2)}';

// Are two dates on the same calendar day?
bool isSameDay(DateTime a, DateTime b) {
  return a.year == b.year && a.month == b.month && a.day == b.day;
}

// Are two dates in the same month?
bool isSameMonth(DateTime a, DateTime b) {
  return a.year == b.year && a.month == b.month;
}
