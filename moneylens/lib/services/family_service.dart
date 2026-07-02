import 'api_service.dart';
import '../models/family_member.dart';
import '../models/family_group.dart';
import '../models/family_shared_expense.dart';
import '../models/family_shared_income.dart';
import '../models/family_goal.dart';
import '../models/family_timeline.dart';

class FamilyService {
  final ApiService _api = ApiService();

  // ─── Members ────────────────────────────────────────────────────────
  Future<List<FamilyMember>> getMembers() async {
    final res = await _api.get('/family/members');
    final list = res['members'] as List? ?? [];
    return list.map((e) => FamilyMember.fromJson(e)).toList();
  }

  Future<FamilyMember> addMember(FamilyMember member) async {
    final res = await _api.post('/family/members', member.toJson());
    return FamilyMember.fromJson(res['member'] ?? res);
  }

  Future<FamilyMember> updateMember(FamilyMember member) async {
    final res = await _api.put('/family/members/${member.id}', member.toJson());
    return FamilyMember.fromJson(res['member'] ?? res);
  }

  Future<void> deleteMember(String id) async {
    await _api.delete('/family/members/$id');
  }

  Future<Map<String, dynamic>> getMemberDetail(String id) async {
    return await _api.get('/family/members/$id');
  }

  // ─── Groups ──────────────────────────────────────────────────────────
  Future<List<FamilyGroup>> getGroups() async {
    final res = await _api.get('/family/groups');
    final list = res['groups'] as List? ?? [];
    return list.map((e) => FamilyGroup.fromJson(e)).toList();
  }

  Future<FamilyGroup> createGroup(String name, List<String> memberIds) async {
    final res = await _api.post('/family/groups', {'name': name, 'member_ids': memberIds});
    return FamilyGroup.fromJson(res['group'] ?? res);
  }

  Future<FamilyGroup> updateGroup(String id, Map<String, dynamic> body) async {
    final res = await _api.put('/family/groups/$id', body);
    return FamilyGroup.fromJson(res['group'] ?? res);
  }

  Future<void> deleteGroup(String id) async {
    await _api.delete('/family/groups/$id');
  }

  // ─── Dashboard ──────────────────────────────────────────────────────
  Future<Map<String, dynamic>> getDashboard() async {
    return await _api.get('/family/dashboard');
  }

  // ─── Analytics ──────────────────────────────────────────────────────
  Future<Map<String, dynamic>> getAnalytics() async {
    return await _api.get('/family/analytics');
  }

  // ─── Shared Expenses ────────────────────────────────────────────────
  Future<List<FamilySharedExpense>> getSharedExpenses() async {
    final res = await _api.get('/family/shared-expenses');
    final list = res['shared_expenses'] as List? ?? [];
    return list.map((e) => FamilySharedExpense.fromJson(e)).toList();
  }

  Future<FamilySharedExpense> addSharedExpense(Map<String, dynamic> body) async {
    final res = await _api.post('/family/shared-expenses', body);
    return FamilySharedExpense.fromJson(res['shared_expense'] ?? res);
  }

  Future<FamilySharedExpense> updateSharedExpense(String id, Map<String, dynamic> body) async {
    final res = await _api.put('/family/shared-expenses/$id', body);
    return FamilySharedExpense.fromJson(res['shared_expense'] ?? res);
  }

  Future<void> deleteSharedExpense(String id) async {
    await _api.delete('/family/shared-expenses/$id');
  }

  // ─── Shared Income ──────────────────────────────────────────────────
  Future<List<FamilySharedIncome>> getSharedIncome() async {
    final res = await _api.get('/family/shared-income');
    final list = res['shared_income'] as List? ?? [];
    return list.map((e) => FamilySharedIncome.fromJson(e)).toList();
  }

  Future<FamilySharedIncome> addSharedIncome(Map<String, dynamic> body) async {
    final res = await _api.post('/family/shared-income', body);
    return FamilySharedIncome.fromJson(res['shared_income'] ?? res);
  }

  Future<FamilySharedIncome> updateSharedIncome(String id, Map<String, dynamic> body) async {
    final res = await _api.put('/family/shared-income/$id', body);
    return FamilySharedIncome.fromJson(res['shared_income'] ?? res);
  }

  Future<void> deleteSharedIncome(String id) async {
    await _api.delete('/family/shared-income/$id');
  }

  // ─── Family Goals ───────────────────────────────────────────────────
  Future<List<FamilyGoal>> getFamilyGoals() async {
    final res = await _api.get('/family/goals');
    final list = res['family_goals'] as List? ?? [];
    return list.map((e) => FamilyGoal.fromJson(e)).toList();
  }

  Future<FamilyGoal> addFamilyGoal(Map<String, dynamic> body) async {
    final res = await _api.post('/family/goals', body);
    return FamilyGoal.fromJson(res['family_goal'] ?? res);
  }

  Future<FamilyGoal> updateFamilyGoal(String id, Map<String, dynamic> body) async {
    final res = await _api.put('/family/goals/$id', body);
    return FamilyGoal.fromJson(res['family_goal'] ?? res);
  }

  Future<void> deleteFamilyGoal(String id) async {
    await _api.delete('/family/goals/$id');
  }

  Future<void> addGoalContribution(Map<String, dynamic> body) async {
    await _api.post('/family/goals/contributions', body);
  }

  // ─── Timeline ───────────────────────────────────────────────────────
  Future<List<FamilyTimelineEvent>> getTimeline({int limit = 50, int offset = 0}) async {
    final res = await _api.get('/family/timeline?limit=$limit&offset=$offset');
    final list = res['timeline'] as List? ?? [];
    return list.map((e) => FamilyTimelineEvent.fromJson(e)).toList();
  }

  // ─── AI Insights ────────────────────────────────────────────────────
  Future<List<Map<String, dynamic>>> getAIInsights() async {
    final res = await _api.get('/family/ai-insights');
    final list = res['insights'] as List? ?? [];
    return list.map((e) => e as Map<String, dynamic>).toList();
  }

  // ─── Reports ────────────────────────────────────────────────────────
  Future<List<Map<String, dynamic>>> getReports() async {
    final res = await _api.get('/family/reports');
    final list = res['reports'] as List? ?? [];
    return list.map((e) => e as Map<String, dynamic>).toList();
  }

  Future<Map<String, dynamic>> generateReport(Map<String, dynamic> body) async {
    final res = await _api.post('/family/reports', body);
    return res['report'] ?? res;
  }
}
