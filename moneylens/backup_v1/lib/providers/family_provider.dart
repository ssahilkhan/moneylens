import 'package:flutter/material.dart';
import '../models/family_member.dart';
import '../models/family_group.dart';
import '../services/group_service.dart';
import '../services/family_analytics_engine.dart';
import '../services/expense_service.dart';

class FamilyProvider extends ChangeNotifier {
  final GroupService _groupService = GroupService();
  final ExpenseService _expenseService = ExpenseService();

  List<FamilyMember> _members = [];
  List<FamilyGroup> _groups = [];
  Map<String, dynamic>? _analytics;
  bool _isLoading = false;
  String? _error;

  List<FamilyMember> get members => _members;
  List<FamilyGroup> get groups => _groups;
  Map<String, dynamic>? get analytics => _analytics;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> loadMembers() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      _members = await _groupService.getMembers();
    } catch (e) {
      _error = e.toString();
    }
    _isLoading = false;
    notifyListeners();
  }

  Future<void> addMember(FamilyMember member) async {
    try {
      final created = await _groupService.addMember(member);
      _members.add(created);
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  Future<void> updateMember(FamilyMember member) async {
    try {
      final updated = await _groupService.updateMember(member);
      final idx = _members.indexWhere((m) => m.id == member.id);
      if (idx != -1) {
        _members[idx] = updated;
      }
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  Future<void> deleteMember(String id) async {
    try {
      await _groupService.deleteMember(id);
      _members.removeWhere((m) => m.id == id);
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  Future<void> loadGroups() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      _groups = await _groupService.getGroups();
    } catch (e) {
      _error = e.toString();
    }
    _isLoading = false;
    notifyListeners();
  }

  Future<void> createGroup(String name, List<String> memberIds) async {
    try {
      final sorted = List<String>.from(memberIds)..sort();
      final groupKey = sorted.join('-');
      final group = await _groupService.createGroup({
        'name': name,
        'group_key': groupKey,
        'member_ids': memberIds,
      });
      _groups.add(group);
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  Future<void> deleteGroup(String id) async {
    try {
      await _groupService.deleteGroup(id);
      _groups.removeWhere((g) => g.id == id);
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  Future<void> computeAnalytics() async {
    _isLoading = true;
    notifyListeners();
    try {
      final expenses = await _expenseService.getExpenses();
      _analytics = FamilyAnalyticsEngine.compute(
        members: _members,
        expenses: expenses.map((e) => e.toJson()).toList(),
      );
    } catch (e) {
      _error = e.toString();
    }
    _isLoading = false;
    notifyListeners();
  }

  FamilyMember? memberById(String id) {
    try {
      return _members.firstWhere((m) => m.id == id);
    } catch (_) {
      return null;
    }
  }

  List<FamilyMember> membersByIds(List<String> ids) {
    return _members.where((m) => ids.contains(m.id)).toList();
  }

  double spendingForMember(String memberName) {
    if (_analytics == null) return 0;
    final ind = _analytics!['individualSpending'] as Map<String, dynamic>? ?? {};
    return (ind[memberName] ?? 0).toDouble();
  }

  double spendingForGroup(List<String> memberIds) {
    if (_analytics == null) return 0;
    final membersInGroup = membersByIds(memberIds);
    double total = 0;
    for (final m in membersInGroup) {
      total += spendingForMember(m.name);
    }
    return total;
  }

  void refresh() {
    notifyListeners();
  }
}
