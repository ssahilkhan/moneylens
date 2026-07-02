import 'package:flutter/material.dart';
import '../services/ai_coach_service.dart';

class AiCoachProvider extends ChangeNotifier {
  final AiCoachService _service = AiCoachService();

  Map<String, dynamic>? _dashboard;
  Map<String, dynamic>? _insights;
  Map<String, dynamic>? _forecast;
  Map<String, dynamic>? _goals;
  Map<String, dynamic>? _family;
  Map<String, dynamic>? _trips;
  Map<String, dynamic>? _investments;
  Map<String, dynamic>? _emergencyFund;

  bool _isLoadingDashboard = false;
  bool _isLoadingInsights = false;
  bool _isLoadingForecast = false;
  bool _isLoadingGoals = false;
  bool _isLoadingFamily = false;
  bool _isLoadingTrips = false;
  bool _isLoadingInvestments = false;
  bool _isLoadingEmergencyFund = false;
  bool _isLoadingAll = false;

  String? _error;

  Map<String, dynamic>? get dashboard => _dashboard;
  Map<String, dynamic>? get insights => _insights;
  Map<String, dynamic>? get forecast => _forecast;
  Map<String, dynamic>? get goals => _goals;
  Map<String, dynamic>? get family => _family;
  Map<String, dynamic>? get trips => _trips;
  Map<String, dynamic>? get investments => _investments;
  Map<String, dynamic>? get emergencyFund => _emergencyFund;

  bool get isLoadingDashboard => _isLoadingDashboard;
  bool get isLoadingInsights => _isLoadingInsights;
  bool get isLoadingForecast => _isLoadingForecast;
  bool get isLoadingGoals => _isLoadingGoals;
  bool get isLoadingFamily => _isLoadingFamily;
  bool get isLoadingTrips => _isLoadingTrips;
  bool get isLoadingInvestments => _isLoadingInvestments;
  bool get isLoadingEmergencyFund => _isLoadingEmergencyFund;
  bool get isLoadingAll => _isLoadingAll;
  bool get isLoadingAny => _isLoadingDashboard || _isLoadingInsights || _isLoadingForecast ||
      _isLoadingGoals || _isLoadingFamily || _isLoadingTrips || _isLoadingInvestments ||
      _isLoadingEmergencyFund;

  String? get error => _error;

  Future<void> refreshAll() async {
    _isLoadingAll = true;
    _error = null;
    notifyListeners();
    await Future.wait([
      loadDashboard(),
      loadInsights(),
      loadForecast(),
      loadGoals(),
      loadFamily(),
      loadTrips(),
      loadInvestments(),
      loadEmergencyFund(),
    ]);
    _isLoadingAll = false;
    notifyListeners();
  }

  Future<void> loadDashboard() async {
    _isLoadingDashboard = true;
    notifyListeners();
    try {
      _dashboard = await _service.getDashboard();
    } catch (e) {
      _error = e.toString();
    }
    _isLoadingDashboard = false;
    notifyListeners();
  }

  Future<void> loadInsights() async {
    _isLoadingInsights = true;
    notifyListeners();
    try {
      _insights = await _service.getInsights();
    } catch (e) {
      _error = e.toString();
    }
    _isLoadingInsights = false;
    notifyListeners();
  }

  Future<void> loadForecast() async {
    _isLoadingForecast = true;
    notifyListeners();
    try {
      _forecast = await _service.getForecast();
    } catch (e) {
      _error = e.toString();
    }
    _isLoadingForecast = false;
    notifyListeners();
  }

  Future<void> loadGoals() async {
    _isLoadingGoals = true;
    notifyListeners();
    try {
      _goals = await _service.getGoals();
    } catch (e) {
      _error = e.toString();
    }
    _isLoadingGoals = false;
    notifyListeners();
  }

  Future<void> loadFamily() async {
    _isLoadingFamily = true;
    notifyListeners();
    try {
      _family = await _service.getFamily();
    } catch (e) {
      _error = e.toString();
    }
    _isLoadingFamily = false;
    notifyListeners();
  }

  Future<void> loadTrips() async {
    _isLoadingTrips = true;
    notifyListeners();
    try {
      _trips = await _service.getTrips();
    } catch (e) {
      _error = e.toString();
    }
    _isLoadingTrips = false;
    notifyListeners();
  }

  Future<void> loadInvestments() async {
    _isLoadingInvestments = true;
    notifyListeners();
    try {
      _investments = await _service.getInvestments();
    } catch (e) {
      _error = e.toString();
    }
    _isLoadingInvestments = false;
    notifyListeners();
  }

  Future<void> loadEmergencyFund() async {
    _isLoadingEmergencyFund = true;
    notifyListeners();
    try {
      _emergencyFund = await _service.getEmergencyFund();
    } catch (e) {
      _error = e.toString();
    }
    _isLoadingEmergencyFund = false;
    notifyListeners();
  }
}
