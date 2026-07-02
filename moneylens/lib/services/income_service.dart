import 'api_service.dart';

class IncomeService {
  final ApiService _api = ApiService();

  // Dashboard
  Future<Map<String, dynamic>> getDashboardData(int year, int month) async {
    return await _api.get('/income/dashboard?year=$year&month=$month');
  }

  // Sources
  Future<List<dynamic>> getIncomeSources() async {
    final res = await _api.get('/income/sources');
    return res['sources'] as List;
  }

  Future<Map<String, dynamic>> addIncomeSource(Map<String, dynamic> body) async {
    return await _api.post('/income/sources', body);
  }

  Future<Map<String, dynamic>> updateIncomeSource(int id, Map<String, dynamic> body) async {
    return await _api.put('/income/sources/$id', body);
  }

  Future<void> deleteIncomeSource(int id) async {
    await _api.delete('/income/sources/$id');
  }

  // Transactions
  Future<Map<String, dynamic>> getTransactions({int? year, int? month, String? type, int? limit, String? startDate, String? endDate, String? sourceName, String? sort, String? search}) async {
    final params = <String, String>{};
    if (year != null) params['year'] = year.toString();
    if (month != null) params['month'] = month.toString();
    if (type != null) params['type'] = type;
    if (limit != null) params['limit'] = limit.toString();
    if (startDate != null) params['start_date'] = startDate;
    if (endDate != null) params['end_date'] = endDate;
    if (sourceName != null) params['source_name'] = sourceName;
    if (sort != null) params['sort'] = sort;
    if (search != null) params['search'] = search;
    final query = params.entries.map((e) => '${e.key}=${Uri.encodeComponent(e.value)}').join('&');
    return await _api.get('/income/transactions${query.isNotEmpty ? '?$query' : ''}');
  }

  Future<Map<String, dynamic>> addTransaction(Map<String, dynamic> body) async {
    return await _api.post('/income/transactions', body);
  }

  Future<Map<String, dynamic>> updateTransaction(int id, Map<String, dynamic> body) async {
    return await _api.put('/income/transactions/$id', body);
  }

  Future<void> deleteTransaction(int id) async {
    await _api.delete('/income/transactions/$id');
  }

  // Salary
  Future<Map<String, dynamic>> getSalaryHistory() async {
    return await _api.get('/income/salary');
  }

  Future<Map<String, dynamic>> addSalaryRecord(Map<String, dynamic> body) async {
    return await _api.post('/income/salary', body);
  }

  Future<Map<String, dynamic>> updateSalaryRecord(int id, Map<String, dynamic> body) async {
    return await _api.put('/income/salary/$id', body);
  }

  Future<void> deleteSalaryRecord(int id) async {
    await _api.delete('/income/salary/$id');
  }

  // Promotions
  Future<Map<String, dynamic>> addPromotion(Map<String, dynamic> body) async {
    return await _api.post('/income/promotions', body);
  }

  Future<void> deletePromotion(int id) async {
    await _api.delete('/income/promotions/$id');
  }

  // Analytics
  Future<Map<String, dynamic>> getIncomeAnalytics(int year) async {
    return await _api.get('/income/analytics?year=$year');
  }

  // Forecasting
  Future<Map<String, dynamic>> getIncomeForecast() async {
    return await _api.get('/income/forecast');
  }

  // Reports
  Future<Map<String, dynamic>> getIncomeReports({int? year, int? month, String? startDate, String? endDate, String? type}) async {
    final params = <String, String>{};
    if (year != null) params['year'] = year.toString();
    if (month != null) params['month'] = month.toString();
    if (startDate != null) params['start_date'] = startDate;
    if (endDate != null) params['end_date'] = endDate;
    if (type != null) params['type'] = type;
    final query = params.entries.map((e) => '${e.key}=${Uri.encodeComponent(e.value)}').join('&');
    return await _api.get('/income/reports${query.isNotEmpty ? '?$query' : ''}');
  }

  // AI Insights
  Future<Map<String, dynamic>> getIncomeInsights() async {
    return await _api.get('/income/insights');
  }

  // Daily Profits
  Future<List<dynamic>> getDailyProfits(int year, int month) async {
    final res = await _api.get('/income/daily-profit?year=$year&month=$month');
    return res['days'] as List;
  }
}
