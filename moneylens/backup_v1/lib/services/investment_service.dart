import 'api_service.dart';
import '../models/investment.dart';

class InvestmentService {
  final ApiService _api = ApiService();

  Future<List<Investment>> getInvestments() async {
    final res = await _api.get('/investments');
    final list = res['investments'] as List;
    return list.map((i) => Investment.fromJson(i)).toList();
  }

  Future<Investment> addInvestment(Investment investment) async {
    final res = await _api.post('/investments', investment.toJson());
    return Investment.fromJson(res['investment']);
  }

  Future<Investment> updateInvestment(Investment investment) async {
    final res = await _api.put('/investments/${investment.id}', investment.toJson());
    return Investment.fromJson(res['investment']);
  }

  Future<void> deleteInvestment(String id) async {
    await _api.delete('/investments/$id');
  }
}
