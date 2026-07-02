import 'api_service.dart';

class AiCoachService {
  final ApiService _api = ApiService();

  Future<Map<String, dynamic>> getDashboard() async {
    return _api.get('/ai/dashboard');
  }

  Future<Map<String, dynamic>> getInsights() async {
    return _api.get('/ai/insights');
  }

  Future<Map<String, dynamic>> getForecast() async {
    return _api.get('/ai/forecast');
  }

  Future<Map<String, dynamic>> getGoals() async {
    return _api.get('/ai/goals');
  }

  Future<Map<String, dynamic>> getFamily() async {
    return _api.get('/ai/family');
  }

  Future<Map<String, dynamic>> getTrips() async {
    return _api.get('/ai/trips');
  }

  Future<Map<String, dynamic>> getInvestments() async {
    return _api.get('/ai/investments');
  }

  Future<Map<String, dynamic>> getEmergencyFund() async {
    return _api.get('/ai/emergency-fund');
  }
}
