import 'api_service.dart';
import '../models/goal.dart';

class GoalService {
  final ApiService _api = ApiService();

  Future<List<Goal>> getGoals() async {
    final res = await _api.get('/goals');
    final list = res['goals'] as List;
    return list.map((g) => Goal.fromJson(g)).toList();
  }

  Future<Goal> addGoal(Goal goal) async {
    final res = await _api.post('/goals', goal.toJson());
    return Goal.fromJson(res['goal']);
  }

  Future<Goal> updateGoal(Goal goal) async {
    final res = await _api.put('/goals/${goal.id}', goal.toJson());
    return Goal.fromJson(res['goal']);
  }

  Future<void> deleteGoal(String id) async {
    await _api.delete('/goals/$id');
  }
}
