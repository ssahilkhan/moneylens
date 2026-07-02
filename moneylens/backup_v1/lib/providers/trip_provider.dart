import 'package:flutter/material.dart';
import '../models/trip.dart';
import '../services/trip_service.dart';

class TripProvider extends ChangeNotifier {
  final TripService _tripService = TripService();
  List<Trip> _trips = [];
  List<TripMember> _members = [];
  List<TripExpense> _expenses = [];
  Map<String, dynamic>? _settlements;
  bool _isLoading = false;

  List<Trip> get trips => _trips;
  List<TripMember> get members => _members;
  List<TripExpense> get expenses => _expenses;
  Map<String, dynamic>? get settlements => _settlements;
  bool get isLoading => _isLoading;

  Future<void> loadTrips() async {
    _isLoading = true;
    notifyListeners();
    try {
      _trips = await _tripService.getTrips();
    } catch (_) {}
    _isLoading = false;
    notifyListeners();
  }

  Future<Trip> addTrip(Trip trip) async {
    final added = await _tripService.addTrip(trip);
    _trips.insert(0, added);
    notifyListeners();
    return added;
  }

  Future<void> deleteTrip(String id) async {
    await _tripService.deleteTrip(id);
    _trips.removeWhere((t) => t.id == id);
    notifyListeners();
  }

  Future<void> loadMembers(String tripId) async {
    try {
      _members = await _tripService.getMembers(tripId);
      notifyListeners();
    } catch (_) {}
  }

  Future<TripMember> addMember(String tripId, TripMember member) async {
    final added = await _tripService.addMember(tripId, member);
    _members.add(added);
    notifyListeners();
    return added;
  }

  Future<void> deleteMember(String id) async {
    await _tripService.deleteMember(id);
    _members.removeWhere((m) => m.id == id);
    notifyListeners();
  }

  Future<void> loadExpenses(String tripId) async {
    try {
      _expenses = await _tripService.getExpenses(tripId);
      notifyListeners();
    } catch (_) {}
  }

  Future<TripExpense> addExpense(String tripId, TripExpense expense) async {
    final added = await _tripService.addExpense(tripId, expense);
    _expenses.insert(0, added);
    notifyListeners();
    return added;
  }

  Future<void> deleteExpense(String id) async {
    await _tripService.deleteExpense(id);
    _expenses.removeWhere((e) => e.id == id);
    notifyListeners();
  }

  Future<void> loadSettlements(String tripId) async {
    try {
      _settlements = await _tripService.getSettlements(tripId);
      notifyListeners();
    } catch (_) {}
  }

  double get totalContributions =>
      _members.fold<double>(0, (s, m) => s + m.contribution);

  double get totalExpenses =>
      _expenses.fold<double>(0, (s, e) => s + e.amount);
}