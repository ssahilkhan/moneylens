import 'package:flutter/material.dart';
import '../services/income_service.dart';

class IncomeProvider extends ChangeNotifier {
  final IncomeService _incomeService = IncomeService();

  Map<String, dynamic>? _dashboardData;
  List<Map<String, dynamic>> _dailyProfitDays = [];
  List<Map<String, dynamic>> _recentIncomeTransactions = [];
  List<Map<String, dynamic>> _transactions = [];
  List<Map<String, dynamic>> _incomeSources = [];
  bool _isLoading = false;

  Map<String, dynamic>? get dashboardData => _dashboardData;
  List<Map<String, dynamic>> get dailyProfitDays => _dailyProfitDays;
  List<Map<String, dynamic>> get recentIncomeTransactions =>
      _recentIncomeTransactions;
  List<Map<String, dynamic>> get transactions => _transactions;
  List<Map<String, dynamic>> get incomeSources => _incomeSources;
  bool get isLoading => _isLoading;

  Future<void> refreshAll({int? year, int? month}) async {
    final now = DateTime.now();
    final y = year ?? now.year;
    final m = month ?? now.month;
    _isLoading = true;
    notifyListeners();
    try {
      _dashboardData = await _incomeService.getDashboardData(y, m);
      final recent = _dashboardData?['recent_transactions'];
      if (recent is List) {
        _recentIncomeTransactions =
            recent.cast<Map<String, dynamic>>().take(10).toList();
      }
      _dailyProfitDays = _parseDailyProfits(_dashboardData);
    } catch (_) {}
    _isLoading = false;
    notifyListeners();
  }

  Future<void> loadTransactions() async {
    _isLoading = true;
    notifyListeners();
    try {
      final list = await _incomeService.getTransactions();
      _transactions = list.cast<Map<String, dynamic>>();
    } catch (_) {}
    _isLoading = false;
    notifyListeners();
  }

  Future<void> loadIncomeSources() async {
    _isLoading = true;
    notifyListeners();
    try {
      final list = await _incomeService.getIncomeSources();
      _incomeSources = list.cast<Map<String, dynamic>>();
    } catch (_) {}
    _isLoading = false;
    notifyListeners();
  }

  Future<void> addTransaction(Map<String, dynamic> body) async {
    await _incomeService.addTransaction(body);
    await refreshAll();
  }

  Future<void> addIncomeSource(Map<String, dynamic> body) async {
    await _incomeService.addIncomeSource(body);
    await loadIncomeSources();
  }

  List<Map<String, dynamic>> _parseDailyProfits(
      Map<String, dynamic>? data) {
    if (data == null) return [];
    final profits = data['daily_profits'];
    if (profits is List) {
      return profits.cast<Map<String, dynamic>>();
    }
    return [];
  }
}
