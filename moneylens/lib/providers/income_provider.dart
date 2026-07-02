import 'package:flutter/material.dart';
import '../services/income_service.dart';

class IncomeProvider extends ChangeNotifier {
  final IncomeService _incomeService = IncomeService();

  Map<String, dynamic>? _dashboardData;
  List<Map<String, dynamic>> _dailyProfitDays = [];
  List<Map<String, dynamic>> _recentIncomeTransactions = [];
  List<Map<String, dynamic>> _transactions = [];
  List<Map<String, dynamic>> _incomeSources = [];
  Map<String, dynamic>? _salaryData;
  Map<String, dynamic>? _analyticsData;
  Map<String, dynamic>? _forecastData;
  Map<String, dynamic>? _reportData;
  List<Map<String, dynamic>> _incomeInsights = [];
  bool _isLoading = false;
  String? _error;

  // Month/year selectors
  int _selectedYear = DateTime.now().year;
  int _selectedMonth = DateTime.now().month;

  // Getters
  Map<String, dynamic>? get dashboardData => _dashboardData;
  List<Map<String, dynamic>> get dailyProfitDays => _dailyProfitDays;
  List<Map<String, dynamic>> get recentIncomeTransactions => _recentIncomeTransactions;
  List<Map<String, dynamic>> get transactions => _transactions;
  List<Map<String, dynamic>> get incomeSources => _incomeSources;
  Map<String, dynamic>? get salaryData => _salaryData;
  Map<String, dynamic>? get analyticsData => _analyticsData;
  Map<String, dynamic>? get forecastData => _forecastData;
  Map<String, dynamic>? get reportData => _reportData;
  List<Map<String, dynamic>> get incomeInsights => _incomeInsights;
  bool get isLoading => _isLoading;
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
    _isLoading = true;
    notifyListeners();
    try {
      await Future.wait([
        _loadDashboard(),
        loadIncomeSources(),
      ]);
    } catch (e) {
      _error = e.toString();
    }
    _isLoading = false;
    notifyListeners();
  }

  Future<void> _loadDashboard() async {
    try {
      _dashboardData = await _incomeService.getDashboardData(_selectedYear, _selectedMonth);
      final recent = _dashboardData?['recent_transactions'];
      if (recent is List) {
        _recentIncomeTransactions = recent.cast<Map<String, dynamic>>().take(10).toList();
      }
    } catch (_) {}
  }

  // Dashboard
  Future<void> loadDashboard() async {
    _isLoading = true;
    notifyListeners();
    try {
      await _loadDashboard();
    } catch (e) {
      _error = e.toString();
    }
    _isLoading = false;
    notifyListeners();
  }

  Future<void> loadDailyProfits() async {
    try {
      _dailyProfitDays = (await _incomeService.getDailyProfits(_selectedYear, _selectedMonth))
          .cast<Map<String, dynamic>>();
      notifyListeners();
    } catch (_) {}
  }

  // Sources
  Future<void> loadIncomeSources() async {
    _isLoading = true;
    notifyListeners();
    try {
      final list = await _incomeService.getIncomeSources();
      _incomeSources = list.cast<Map<String, dynamic>>();
    } catch (e) {
      _error = e.toString();
    }
    _isLoading = false;
    notifyListeners();
  }

  Future<void> addIncomeSource(Map<String, dynamic> body) async {
    await _incomeService.addIncomeSource(body);
    await loadIncomeSources();
  }

  Future<void> updateIncomeSource(int id, Map<String, dynamic> body) async {
    await _incomeService.updateIncomeSource(id, body);
    await loadIncomeSources();
  }

  Future<void> deleteIncomeSource(int id) async {
    await _incomeService.deleteIncomeSource(id);
    await loadIncomeSources();
  }

  // Transactions
  Future<void> loadTransactions({int? year, int? month, String? type, int? limit, String? startDate, String? endDate, String? sourceName, String? sort, String? search}) async {
    _isLoading = true;
    notifyListeners();
    try {
      final res = await _incomeService.getTransactions(
        year: year, month: month, type: type, limit: limit,
        startDate: startDate, endDate: endDate, sourceName: sourceName,
        sort: sort, search: search,
      );
      _transactions = (res['transactions'] as List).cast<Map<String, dynamic>>();
    } catch (e) {
      _error = e.toString();
    }
    _isLoading = false;
    notifyListeners();
  }

  Future<void> addTransaction(Map<String, dynamic> body) async {
    _isLoading = true;
    notifyListeners();
    try {
      await _incomeService.addTransaction(body);
      await _loadDashboard();
      await loadTransactions();
    } catch (e) {
      _error = e.toString();
    }
    _isLoading = false;
    notifyListeners();
  }

  Future<void> updateTransaction(int id, Map<String, dynamic> body) async {
    _isLoading = true;
    notifyListeners();
    try {
      await _incomeService.updateTransaction(id, body);
      await loadTransactions();
    } catch (e) {
      _error = e.toString();
    }
    _isLoading = false;
    notifyListeners();
  }

  Future<void> deleteTransaction(int id) async {
    _isLoading = true;
    notifyListeners();
    try {
      await _incomeService.deleteTransaction(id);
      await loadTransactions();
      await _loadDashboard();
    } catch (e) {
      _error = e.toString();
    }
    _isLoading = false;
    notifyListeners();
  }

  // Salary
  Future<void> loadSalaryHistory() async {
    _isLoading = true;
    notifyListeners();
    try {
      _salaryData = await _incomeService.getSalaryHistory();
    } catch (e) {
      _error = e.toString();
    }
    _isLoading = false;
    notifyListeners();
  }

  Future<void> addSalaryRecord(Map<String, dynamic> body) async {
    _isLoading = true;
    notifyListeners();
    try {
      await _incomeService.addSalaryRecord(body);
      await loadSalaryHistory();
      await _loadDashboard();
    } catch (e) {
      _error = e.toString();
    }
    _isLoading = false;
    notifyListeners();
  }

  Future<void> addPromotion(Map<String, dynamic> body) async {
    _isLoading = true;
    notifyListeners();
    try {
      await _incomeService.addPromotion(body);
      await loadSalaryHistory();
    } catch (e) {
      _error = e.toString();
    }
    _isLoading = false;
    notifyListeners();
  }

  Future<void> deletePromotion(int id) async {
    _isLoading = true;
    notifyListeners();
    try {
      await _incomeService.deletePromotion(id);
      await loadSalaryHistory();
    } catch (e) {
      _error = e.toString();
    }
    _isLoading = false;
    notifyListeners();
  }

  // Analytics
  Future<void> loadIncomeAnalytics({int? year}) async {
    _isLoading = true;
    notifyListeners();
    try {
      _analyticsData = await _incomeService.getIncomeAnalytics(year ?? _selectedYear);
    } catch (e) {
      _error = e.toString();
    }
    _isLoading = false;
    notifyListeners();
  }

  // Forecasting
  Future<void> loadIncomeForecast() async {
    _isLoading = true;
    notifyListeners();
    try {
      _forecastData = await _incomeService.getIncomeForecast();
    } catch (e) {
      _error = e.toString();
    }
    _isLoading = false;
    notifyListeners();
  }

  // Reports
  Future<void> loadIncomeReports({int? year, int? month, String? startDate, String? endDate, String? type}) async {
    _isLoading = true;
    notifyListeners();
    try {
      _reportData = await _incomeService.getIncomeReports(
        year: year, month: month, startDate: startDate, endDate: endDate, type: type,
      );
    } catch (e) {
      _error = e.toString();
    }
    _isLoading = false;
    notifyListeners();
  }

  // Insights
  Future<void> loadIncomeInsights() async {
    _isLoading = true;
    notifyListeners();
    try {
      final res = await _incomeService.getIncomeInsights();
      _incomeInsights = (res['insights'] as List).cast<Map<String, dynamic>>();
    } catch (e) {
      _error = e.toString();
    }
    _isLoading = false;
    notifyListeners();
  }

  double _parseDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    return double.tryParse(value.toString()) ?? 0.0;
  }

  // Helper getters
  double get totalIncome => _parseDouble(_dashboardData?['total_income']);
  double get previousMonthIncome => _parseDouble(_dashboardData?['previous_month_income']);
  double get growthPercentage => _parseDouble(_dashboardData?['growth_percentage']);
  double get yearIncome => _parseDouble(_dashboardData?['year_income']);
  double get monthExpenses => _parseDouble(_dashboardData?['month_expenses']);
  double get netSavings => _parseDouble(_dashboardData?['net_savings']);
  List<dynamic> get sourceBreakdown => _dashboardData?['source_breakdown'] ?? [];
  Map<String, dynamic>? get quickStats => _dashboardData?['quick_stats'];
  Map<String, dynamic>? get stabilityScore => _dashboardData?['stability_score'];
}
