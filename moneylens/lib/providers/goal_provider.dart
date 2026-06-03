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
  String? _aiInsight;

  List<Goal> get goals => _goals;
  bool get isLoading => _isLoading;
  String? get aiInsight => _aiInsight;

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
    try {
      final added = await _goalService.addGoal(goal);
      _goals.add(added);
      notifyListeners();
    } catch (e) {
      rethrow;
    }
  }

  Future<void> updateGoal(Goal goal) async {
    try {
      final updated = await _goalService.updateGoal(goal);
      final idx = _goals.indexWhere((g) => g.id == goal.id);
      if (idx >= 0) _goals[idx] = updated;
      notifyListeners();
    } catch (e) {
      rethrow;
    }
  }

  Future<void> deleteGoal(String id) async {
    try {
      await _goalService.deleteGoal(id);
      _goals.removeWhere((g) => g.id == id);
      notifyListeners();
    } catch (e) {
      rethrow;
    }
  }

  Future<void> getGoalInsight(Goal goal) async {
    try {
      _aiInsight = await _aiService.getGoalInsight(
        goal.title,
        goal.targetAmount,
        goal.currentAmount,
        goal.remainingMonths,
      );
      notifyListeners();
    } catch (_) {
      _aiInsight = null;
    }
  }
}
