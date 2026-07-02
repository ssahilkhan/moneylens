import 'api_service.dart';

class AnalyticsService {
  final ApiService _api = ApiService();

  Future<Map<String, dynamic>> getOverview({int? year, int? month}) async {
    final params = <String, String>{};
    if (year != null) params['year'] = year.toString();
    if (month != null) params['month'] = month.toString();
    final query = params.entries.map((e) => '${e.key}=${e.value}').join('&');
    return _api.get('/analytics/overview${query.isNotEmpty ? '?$query' : ''}');
  }

  Future<Map<String, dynamic>> getCalendar({int? year, int? month}) async {
    final params = <String, String>{};
    if (year != null) params['year'] = year.toString();
    if (month != null) params['month'] = month.toString();
    final query = params.entries.map((e) => '${e.key}=${e.value}').join('&');
    return _api.get('/analytics/calendar${query.isNotEmpty ? '?$query' : ''}');
  }

  Future<Map<String, dynamic>> getExpenseAnalytics({int? year, int? month}) async {
    final params = <String, String>{};
    if (year != null) params['year'] = year.toString();
    if (month != null) params['month'] = month.toString();
    final query = params.entries.map((e) => '${e.key}=${e.value}').join('&');
    return _api.get('/analytics/expenses${query.isNotEmpty ? '?$query' : ''}');
  }

  Future<Map<String, dynamic>> getIncomeAnalytics({int? year, int? month}) async {
    final params = <String, String>{};
    if (year != null) params['year'] = year.toString();
    if (month != null) params['month'] = month.toString();
    final query = params.entries.map((e) => '${e.key}=${e.value}').join('&');
    return _api.get('/analytics/income${query.isNotEmpty ? '?$query' : ''}');
  }

  Future<Map<String, dynamic>> getFamilyAnalytics({int? year, int? month}) async {
    final params = <String, String>{};
    if (year != null) params['year'] = year.toString();
    if (month != null) params['month'] = month.toString();
    final query = params.entries.map((e) => '${e.key}=${e.value}').join('&');
    return _api.get('/analytics/family${query.isNotEmpty ? '?$query' : ''}');
  }

  Future<Map<String, dynamic>> getAiInsights({int? year, int? month}) async {
    final params = <String, String>{};
    if (year != null) params['year'] = year.toString();
    if (month != null) params['month'] = month.toString();
    final query = params.entries.map((e) => '${e.key}=${e.value}').join('&');
    return _api.get('/analytics/ai-insights${query.isNotEmpty ? '?$query' : ''}');
  }
}
