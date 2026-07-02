import 'package:flutter/material.dart';
import '../services/analytics_service.dart';

class AnalyticsProvider extends ChangeNotifier {
  final AnalyticsService _service = AnalyticsService();

  Map<String, dynamic>? _overview;
  Map<String, dynamic>? _calendar;
  Map<String, dynamic>? _expenseAnalytics;
  Map<String, dynamic>? _incomeAnalytics;
  Map<String, dynamic>? _familyAnalytics;
  Map<String, dynamic>? _aiInsights;

  bool _isLoadingOverview = false;
  bool _isLoadingCalendar = false;
  bool _isLoadingExpenses = false;
  bool _isLoadingIncome = false;
  bool _isLoadingFamily = false;
  bool _isLoadingAi = false;

  String? _error;
  int _selectedYear;
  int _selectedMonth;

  AnalyticsProvider()
      : _selectedYear = DateTime.now().year,
        _selectedMonth = DateTime.now().month;

  Map<String, dynamic>? get overview => _overview;
  Map<String, dynamic>? get calendar => _calendar;
  Map<String, dynamic>? get expenseAnalytics => _expenseAnalytics;
  Map<String, dynamic>? get incomeAnalytics => _incomeAnalytics;
  Map<String, dynamic>? get familyAnalytics => _familyAnalytics;
  Map<String, dynamic>? get aiInsights => _aiInsights;

  bool get isLoadingOverview => _isLoadingOverview;
  bool get isLoadingCalendar => _isLoadingCalendar;
  bool get isLoadingExpenses => _isLoadingExpenses;
  bool get isLoadingIncome => _isLoadingIncome;
  bool get isLoadingFamily => _isLoadingFamily;
  bool get isLoadingAi => _isLoadingAi;
  bool get isLoadingAny => _isLoadingOverview || _isLoadingCalendar || _isLoadingExpenses || _isLoadingIncome || _isLoadingFamily || _isLoadingAi;

  String? get error => _error;
  int get selectedYear => _selectedYear;
  int get selectedMonth => _selectedMonth;

  void setMonth(int year, int month) {
    _selectedYear = year;
    _selectedMonth = month;
    notifyListeners();
  }

  void previousMonth() {
    if (_selectedMonth == 1) {
      _selectedMonth = 12;
      _selectedYear--;
    } else {
      _selectedMonth--;
    }
    notifyListeners();
  }

  void nextMonth() {
    if (_selectedMonth == 12) {
      _selectedMonth = 1;
      _selectedYear++;
    } else {
      _selectedMonth++;
    }
    notifyListeners();
  }

  Future<void> refreshAll() async {
    _error = null;
    notifyListeners();
    await Future.wait([
      loadOverview(),
      loadCalendar(),
      loadExpenseAnalytics(),
      loadIncomeAnalytics(),
      loadFamilyAnalytics(),
      loadAiInsights(),
    ]);
  }

  Future<void> loadOverview() async {
    _isLoadingOverview = true;
    notifyListeners();
    try {
      _overview = await _service.getOverview(year: _selectedYear, month: _selectedMonth);
    } catch (e) {
      _error = e.toString();
    }
    _isLoadingOverview = false;
    notifyListeners();
  }

  Future<void> loadCalendar() async {
    _isLoadingCalendar = true;
    notifyListeners();
    try {
      _calendar = await _service.getCalendar(year: _selectedYear, month: _selectedMonth);
    } catch (e) {
      _error = e.toString();
    }
    _isLoadingCalendar = false;
    notifyListeners();
  }

  Future<void> loadExpenseAnalytics() async {
    _isLoadingExpenses = true;
    notifyListeners();
    try {
      _expenseAnalytics = await _service.getExpenseAnalytics(year: _selectedYear, month: _selectedMonth);
    } catch (e) {
      _error = e.toString();
    }
    _isLoadingExpenses = false;
    notifyListeners();
  }

  Future<void> loadIncomeAnalytics() async {
    _isLoadingIncome = true;
    notifyListeners();
    try {
      _incomeAnalytics = await _service.getIncomeAnalytics(year: _selectedYear, month: _selectedMonth);
    } catch (e) {
      _error = e.toString();
    }
    _isLoadingIncome = false;
    notifyListeners();
  }

  Future<void> loadFamilyAnalytics() async {
    _isLoadingFamily = true;
    notifyListeners();
    try {
      _familyAnalytics = await _service.getFamilyAnalytics(year: _selectedYear, month: _selectedMonth);
    } catch (e) {
      _error = e.toString();
    }
    _isLoadingFamily = false;
    notifyListeners();
  }

  Future<void> loadAiInsights() async {
    _isLoadingAi = true;
    notifyListeners();
    try {
      _aiInsights = await _service.getAiInsights(year: _selectedYear, month: _selectedMonth);
    } catch (e) {
      _error = e.toString();
    }
    _isLoadingAi = false;
    notifyListeners();
  }
}
