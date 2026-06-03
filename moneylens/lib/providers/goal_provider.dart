import 'dart:collection';
import 'package:flutter/material.dart';
import '../models/goal.dart';
import '../services/goal_service.dart';
import '../services/ai_service.dart';
import '../services/notification_service.dart';

class GoalProvider extends ChangeNotifier {
  final GoalService _goalService = GoalService();
  final AiService _aiService = AiService();

  List<Goal> _goals = [];
  bool _isLoading = false;
  final Map<String, String> _aiInsights = {};

  List<Goal> get goals => _goals;
  bool get isLoading => _isLoading;
  UnmodifiableMapView<String, String> get aiInsights => UnmodifiableMapView(_aiInsights);

  Future<void> loadGoals() async {
    _isLoading = true;
    notifyListeners();
    try {
      _goals = await _goalService.getGoals();
      NotificationService().checkGoalDeadlines(_goals);
    } catch (_) {}
    _isLoading = false;
    notifyListeners();
  }

  Future<void> addGoal(Goal goal) async {
    final added = await _goalService.addGoal(goal);
    _goals.add(added);
    notifyListeners();
  }

  Future<void> updateGoal(Goal goal) async {
    final updated = await _goalService.updateGoal(goal);
    final idx = _goals.indexWhere((g) => g.id == goal.id);
    if (idx >= 0) _goals[idx] = updated;
    notifyListeners();
  }

  Future<void> deleteGoal(String id) async {
    await _goalService.deleteGoal(id);
    _goals.removeWhere((g) => g.id == id);
    _aiInsights.remove(id);
    notifyListeners();
  }

  Future<void> getGoalInsight(Goal goal) async {
    try {
      final insight = await _aiService.getGoalInsight(
        goal.title,
        goal.targetAmount,
        goal.currentAmount,
        goal.remainingMonths,
      );
      if (goal.id != null) {
        _aiInsights[goal.id!] = insight;
        notifyListeners();
      }
    } catch (_) {
      if (goal.id != null) {
        _aiInsights.remove(goal.id);
        notifyListeners();
      }
    }
  }
}
