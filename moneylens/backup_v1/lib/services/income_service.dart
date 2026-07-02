import 'api_service.dart';

class IncomeService {
  final ApiService _api = ApiService();

  Future<Map<String, dynamic>> getDashboardData(int year, int month) async {
    return await _api.post('/income/dashboard', {
      'year': year,
      'month': month,
    });
  }

  Future<Map<String, dynamic>> addTransaction(Map<String, dynamic> body) async {
    return await _api.post('/income/transactions', body);
  }

  Future<List<dynamic>> getTransactions() async {
    final res = await _api.get('/income/transactions');
    return res['transactions'] as List;
  }

  Future<List<dynamic>> getDailyProfits(int year, int month) async {
    final res =
        await _api.get('/income/daily-profits?year=$year&month=$month');
    return res['profits'] as List;
  }

  Future<Map<String, dynamic>> addIncomeSource(
      Map<String, dynamic> body) async {
    return await _api.post('/income/sources', body);
  }

  Future<List<dynamic>> getIncomeSources() async {
    final res = await _api.get('/income/sources');
    return res['sources'] as List;
  }
}
