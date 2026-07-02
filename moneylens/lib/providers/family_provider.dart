import 'package:flutter/material.dart';
import '../models/family_member.dart';
import '../models/family_group.dart';
import '../models/family_shared_expense.dart';
import '../models/family_shared_income.dart';
import '../models/family_goal.dart';
import '../models/family_timeline.dart';
import '../services/family_service.dart';

class FamilyProvider extends ChangeNotifier {
  final FamilyService _service = FamilyService();

  // Members
  List<FamilyMember> _members = [];
  Map<String, dynamic>? _memberDetail;
  Map<String, dynamic>? _memberProfile;

  // Groups
  List<FamilyGroup> _groups = [];

  // Dashboard
  Map<String, dynamic>? _dashboardData;

  // Analytics
  Map<String, dynamic>? _analyticsData;

  // Shared Expenses
  List<FamilySharedExpense> _sharedExpenses = [];

  // Shared Income
  List<FamilySharedIncome> _sharedIncome = [];

  // Family Goals
  List<FamilyGoal> _familyGoals = [];

  // Timeline
  List<FamilyTimelineEvent> _timelineEvents = [];

  // AI Insights
  List<Map<String, dynamic>> _aiInsights = [];

  // Reports
  List<Map<String, dynamic>> _reports = [];

  // State
  bool _isLoading = false;
  String? _error;

  // Getters
  List<FamilyMember> get members => _members;
  Map<String, dynamic>? get memberDetail => _memberDetail;
  Map<String, dynamic>? get memberProfile => _memberProfile;
  List<FamilyGroup> get groups => _groups;
  Map<String, dynamic>? get dashboardData => _dashboardData;
  Map<String, dynamic>? get analyticsData => _analyticsData;
  Map<String, dynamic>? get analytics => _analyticsData;
  List<FamilySharedExpense> get sharedExpenses => _sharedExpenses;
  List<FamilySharedIncome> get sharedIncome => _sharedIncome;
  List<FamilyGoal> get familyGoals => _familyGoals;
  List<FamilyTimelineEvent> get timelineEvents => _timelineEvents;
  List<Map<String, dynamic>> get aiInsights => _aiInsights;
  List<Map<String, dynamic>> get reports => _reports;
  bool get isLoading => _isLoading;
  String? get error => _error;

  void clearError() { _error = null; notifyListeners(); }

  // ─── Members ────────────────────────────────────────────────────────
  Future<void> loadMembers() async {
    _isLoading = true; _error = null; notifyListeners();
    try { _members = await _service.getMembers(); }
    catch (e) { _error = e.toString(); }
    _isLoading = false; notifyListeners();
  }

  Future<bool> addMember(FamilyMember member) async {
    try {
      final created = await _service.addMember(member);
      _members.insert(0, created);
      notifyListeners();
      return true;
    } catch (e) { _error = e.toString(); notifyListeners(); return false; }
  }

  Future<bool> updateMember(FamilyMember member) async {
    try {
      final updated = await _service.updateMember(member);
      final idx = _members.indexWhere((m) => m.id == member.id);
      if (idx != -1) _members[idx] = updated;
      notifyListeners();
      return true;
    } catch (e) { _error = e.toString(); notifyListeners(); return false; }
  }

  Future<bool> deleteMember(String id) async {
    try {
      await _service.deleteMember(id);
      _members.removeWhere((m) => m.id == id);
      notifyListeners();
      return true;
    } catch (e) { _error = e.toString(); notifyListeners(); return false; }
  }

  Future<void> loadMemberDetail(String id) async {
    _isLoading = true; notifyListeners();
    try {
      final res = await _service.getMemberDetail(id);
      _memberDetail = res['member'];
      _memberProfile = res['profile'];
    } catch (e) { _error = e.toString(); }
    _isLoading = false; notifyListeners();
  }

  FamilyMember? memberById(String id) {
    try { return _members.firstWhere((m) => m.id == id); } catch (_) { return null; }
  }

  String? memberNameById(String id) => memberById(id)?.name;

  Future<void> loadFamilyMembers() => loadMembers();

  List<FamilyMember> membersByIds(List<String> ids) {
    return _members.where((m) => m.id != null && ids.contains(m.id)).toList();
  }

  double spendingForMember(String id) {
    if (_analyticsData == null) return 0;
    final individual = _pDoubleMap(_analyticsData!['individualSpending']);
    return individual[id] ?? 0;
  }

  // ─── Groups ──────────────────────────────────────────────────────────
  Future<void> loadGroups() async {
    _isLoading = true; _error = null; notifyListeners();
    try { _groups = await _service.getGroups(); }
    catch (e) { _error = e.toString(); }
    _isLoading = false; notifyListeners();
  }

  Future<bool> createGroup(String name, List<String> memberIds) async {
    try {
      final group = await _service.createGroup(name, memberIds);
      _groups.add(group);
      notifyListeners();
      return true;
    } catch (e) { _error = e.toString(); notifyListeners(); return false; }
  }

  Future<bool> deleteGroup(String id) async {
    try {
      await _service.deleteGroup(id);
      _groups.removeWhere((g) => g.id == id);
      notifyListeners();
      return true;
    } catch (e) { _error = e.toString(); notifyListeners(); return false; }
  }

  Future<bool> updateGroup(String id, Map<String, dynamic> body) async {
    try {
      final updated = await _service.updateGroup(id, body);
      final idx = _groups.indexWhere((g) => g.id == id);
      if (idx != -1) _groups[idx] = updated;
      notifyListeners();
      return true;
    } catch (e) { _error = e.toString(); notifyListeners(); return false; }
  }

  double spendingForGroup(List<String> memberIds) {
    if (_analyticsData == null) return 0;
    final individual = _pDoubleMap(_analyticsData!['individualSpending']);
    double total = 0;
    for (final id in memberIds) {
      total += individual[id] ?? 0;
    }
    return total;
  }

  // ─── Dashboard ──────────────────────────────────────────────────────
  Future<void> loadDashboard() async {
    _isLoading = true; notifyListeners();
    try { _dashboardData = await _service.getDashboard(); }
    catch (e) { _error = e.toString(); }
    _isLoading = false; notifyListeners();
  }

  // ─── Analytics ──────────────────────────────────────────────────────
  Future<void> loadAnalytics() async {
    _isLoading = true; notifyListeners();
    try { _analyticsData = await _service.getAnalytics(); }
    catch (e) { _error = e.toString(); }
    _isLoading = false; notifyListeners();
  }

  // ─── Shared Expenses ────────────────────────────────────────────────
  Future<void> loadSharedExpenses() async {
    _isLoading = true; _error = null; notifyListeners();
    try { _sharedExpenses = await _service.getSharedExpenses(); }
    catch (e) { _error = e.toString(); }
    _isLoading = false; notifyListeners();
  }

  Future<bool> addSharedExpense(Map<String, dynamic> body) async {
    try {
      final created = await _service.addSharedExpense(body);
      _sharedExpenses.insert(0, created);
      notifyListeners();
      return true;
    } catch (e) { _error = e.toString(); notifyListeners(); return false; }
  }

  Future<bool> updateSharedExpense(String id, Map<String, dynamic> body) async {
    try {
      final updated = await _service.updateSharedExpense(id, body);
      final idx = _sharedExpenses.indexWhere((e) => e.id == id);
      if (idx != -1) _sharedExpenses[idx] = updated;
      notifyListeners();
      return true;
    } catch (e) { _error = e.toString(); notifyListeners(); return false; }
  }

  Future<bool> deleteSharedExpense(String id) async {
    try {
      await _service.deleteSharedExpense(id);
      _sharedExpenses.removeWhere((e) => e.id == id);
      notifyListeners();
      return true;
    } catch (e) { _error = e.toString(); notifyListeners(); return false; }
  }

  // ─── Shared Income ──────────────────────────────────────────────────
  Future<void> loadSharedIncome() async {
    _isLoading = true; _error = null; notifyListeners();
    try { _sharedIncome = await _service.getSharedIncome(); }
    catch (e) { _error = e.toString(); }
    _isLoading = false; notifyListeners();
  }

  Future<bool> addSharedIncome(Map<String, dynamic> body) async {
    try {
      final created = await _service.addSharedIncome(body);
      _sharedIncome.insert(0, created);
      notifyListeners();
      return true;
    } catch (e) { _error = e.toString(); notifyListeners(); return false; }
  }

  Future<bool> updateSharedIncome(String id, Map<String, dynamic> body) async {
    try {
      final updated = await _service.updateSharedIncome(id, body);
      final idx = _sharedIncome.indexWhere((i) => i.id == id);
      if (idx != -1) _sharedIncome[idx] = updated;
      notifyListeners();
      return true;
    } catch (e) { _error = e.toString(); notifyListeners(); return false; }
  }

  Future<bool> deleteSharedIncome(String id) async {
    try {
      await _service.deleteSharedIncome(id);
      _sharedIncome.removeWhere((i) => i.id == id);
      notifyListeners();
      return true;
    } catch (e) { _error = e.toString(); notifyListeners(); return false; }
  }

  // ─── Family Goals ───────────────────────────────────────────────────
  Future<void> loadFamilyGoals() async {
    _isLoading = true; _error = null; notifyListeners();
    try { _familyGoals = await _service.getFamilyGoals(); }
    catch (e) { _error = e.toString(); }
    _isLoading = false; notifyListeners();
  }

  Future<bool> addFamilyGoal(Map<String, dynamic> body) async {
    try {
      final created = await _service.addFamilyGoal(body);
      _familyGoals.insert(0, created);
      notifyListeners();
      return true;
    } catch (e) { _error = e.toString(); notifyListeners(); return false; }
  }

  Future<bool> updateFamilyGoal(String id, Map<String, dynamic> body) async {
    try {
      final updated = await _service.updateFamilyGoal(id, body);
      final idx = _familyGoals.indexWhere((g) => g.id == id);
      if (idx != -1) _familyGoals[idx] = updated;
      notifyListeners();
      return true;
    } catch (e) { _error = e.toString(); notifyListeners(); return false; }
  }

  Future<bool> deleteFamilyGoal(String id) async {
    try {
      await _service.deleteFamilyGoal(id);
      _familyGoals.removeWhere((g) => g.id == id);
      notifyListeners();
      return true;
    } catch (e) { _error = e.toString(); notifyListeners(); return false; }
  }

  Future<bool> addGoalContribution(Map<String, dynamic> body) async {
    try {
      await _service.addGoalContribution(body);
      await loadFamilyGoals();
      return true;
    } catch (e) { _error = e.toString(); notifyListeners(); return false; }
  }

  // ─── Timeline ───────────────────────────────────────────────────────
  Future<void> loadTimeline({int limit = 50, int offset = 0}) async {
    _isLoading = true; _error = null; notifyListeners();
    try { _timelineEvents = await _service.getTimeline(limit: limit, offset: offset); }
    catch (e) { _error = e.toString(); }
    _isLoading = false; notifyListeners();
  }

  // ─── AI Insights ────────────────────────────────────────────────────
  Future<void> loadAIInsights() async {
    _isLoading = true; notifyListeners();
    try { _aiInsights = await _service.getAIInsights(); }
    catch (e) { _error = e.toString(); }
    _isLoading = false; notifyListeners();
  }

  // ─── Reports ────────────────────────────────────────────────────────
  Future<void> loadReports() async {
    _isLoading = true; notifyListeners();
    try { _reports = await _service.getReports(); }
    catch (e) { _error = e.toString(); }
    _isLoading = false; notifyListeners();
  }

  Future<bool> generateReport(Map<String, dynamic> body) async {
    try {
      await _service.generateReport(body);
      await loadReports();
      return true;
    } catch (e) { _error = e.toString(); notifyListeners(); return false; }
  }

  // ─── Helpers ────────────────────────────────────────────────────────
  double get totalFamilyIncome {
    if (_dashboardData == null) return 0;
    return _pDouble(_dashboardData!['total_income']);
  }

  double get totalFamilyExpenses {
    if (_dashboardData == null) return 0;
    return _pDouble(_dashboardData!['total_expenses']);
  }

  double get totalFamilySavings {
    if (_dashboardData == null) return 0;
    return _pDouble(_dashboardData!['total_savings']);
  }

  double get familyNetWorth {
    if (_dashboardData == null) return 0;
    return _pDouble(_dashboardData!['net_worth']);
  }

  int get healthScore {
    if (_dashboardData == null) return 0;
    return (_pDouble(_dashboardData!['health_score'])).toInt();
  }

  String get healthLabel {
    if (_dashboardData == null) return '';
    return _dashboardData!['health_label']?.toString() ?? '';
  }

  int get activeMemberCount {
    if (_dashboardData == null) return _members.length;
    return (_dashboardData!['active_member_count'] as num?)?.toInt() ?? _members.length;
  }

  void refresh() { notifyListeners(); }

  double _pDouble(dynamic v) {
    if (v == null) return 0;
    if (v is double) return v;
    if (v is int) return v.toDouble();
    return double.tryParse(v.toString()) ?? 0;
  }

  Map<String, double> _pDoubleMap(dynamic v) {
    if (v == null || v is! Map) return {};
    return v.map((k, v) => MapEntry(k.toString(), _pDouble(v)));
  }
}
