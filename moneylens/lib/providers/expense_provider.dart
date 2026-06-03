import 'package:flutter/material.dart';
import '../models/expense.dart';
import '../services/expense_service.dart';
import '../services/ai_service.dart';

class ExpenseProvider extends ChangeNotifier {
  final ExpenseService _expenseService = ExpenseService();
  final AiService _aiService = AiService();

  List<Expense> _expenses = [];
  bool _isLoading = false;
  String? _aiInsight;
  bool _isAnalyzing = false;

  List<Expense> get expenses => _expenses;
  bool get isLoading => _isLoading;
  String? get aiInsight => _aiInsight;
  bool get isAnalyzing => _isAnalyzing;

  double get totalSpending =>
      _expenses.fold<double>(0, (s, e) => s + e.amount);

  Map<String, double> get spendingByCategory {
    final map = <String, double>{};
    for (final e in _expenses) {
      map.update(e.category, (v) => v + e.amount, ifAbsent: () => e.amount);
    }
    return map;
  }

  Future<void> loadExpenses() async {
    _isLoading = true;
    notifyListeners();
    try {
      _expenses = await _expenseService.getExpenses();
    } catch (_) {}
    _isLoading = false;
    notifyListeners();
  }

  Future<void> addExpense(Expense expense) async {
    try {
      final added = await _expenseService.addExpense(expense);
      _expenses.insert(0, added);
      notifyListeners();
    } catch (e) {
      rethrow;
    }
  }

  Future<void> deleteExpense(String id) async {
    try {
      await _expenseService.deleteExpense(id);
      _expenses.removeWhere((e) => e.id == id);
      notifyListeners();
    } catch (e) {
      rethrow;
    }
  }

  Future<String> categorizeExpense(String note, double amount) async {
    try {
      return await _aiService.categorizeExpense(note, amount);
    } catch (_) {
      return 'Other';
    }
  }

  Future<void> analyzeSpending() async {
    _isAnalyzing = true;
    _aiInsight = null;
    notifyListeners();
    try {
      _aiInsight = await _aiService.analyzeSpending(_expenses);
    } catch (e) {
      _aiInsight = 'Unable to analyze right now. Try again later.';
    }
    _isAnalyzing = false;
    notifyListeners();
  }

  List<Expense> getExpensesByMonth(int year, int month) {
    return _expenses.where((e) {
      return e.date.year == year && e.date.month == month;
    }).toList();
  }
}
