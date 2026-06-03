import 'api_service.dart';
import '../models/trip.dart';

class TripService {
  final ApiService _api = ApiService();

  Future<List<Trip>> getTrips() async {
    final res = await _api.get('/trips');
    final list = res['trips'] as List;
    return list.map((t) => Trip.fromJson(t)).toList();
  }

  Future<Trip> getTrip(String id) async {
    final res = await _api.get('/trips/$id');
    return Trip.fromJson(res['trip']);
  }

  Future<Trip> addTrip(Trip trip) async {
    final res = await _api.post('/trips', trip.toJson());
    return Trip.fromJson(res['trip']);
  }

  Future<Trip> updateTrip(Trip trip) async {
    final res = await _api.put('/trips/${trip.id}', trip.toJson());
    return Trip.fromJson(res['trip']);
  }

  Future<void> deleteTrip(String id) async {
    await _api.delete('/trips/$id');
  }

  Future<List<TripMember>> getMembers(String tripId) async {
    final res = await _api.get('/trips/$tripId/members');
    final list = res['members'] as List;
    return list.map((m) => TripMember.fromJson(m)).toList();
  }

  Future<TripMember> addMember(String tripId, TripMember member) async {
    final res = await _api.post('/trips/$tripId/members', member.toJson());
    return TripMember.fromJson(res['member']);
  }

  Future<void> updateMember(TripMember member) async {
    await _api.put('/trips/members/${member.id}', member.toJson());
  }

  Future<void> deleteMember(String id) async {
    await _api.delete('/trips/members/$id');
  }

  Future<List<TripExpense>> getExpenses(String tripId) async {
    final res = await _api.get('/trips/$tripId/expenses');
    final list = res['expenses'] as List;
    return list.map((e) => TripExpense.fromJson(e)).toList();
  }

  Future<TripExpense> addExpense(String tripId, TripExpense expense) async {
    final res = await _api.post('/trips/$tripId/expenses', expense.toJson());
    return TripExpense.fromJson(res['expense']);
  }

  Future<void> deleteExpense(String id) async {
    await _api.delete('/trips/expenses/$id');
  }

  Future<Map<String, dynamic>> getSettlements(String tripId) async {
    final res = await _api.get('/trips/$tripId/settlements');
    return res;
  }

  Future<void> shareTrip(String tripId, String userId, String permission) async {
    await _api.post('/trips/$tripId/share', {
      'shared_with_user_id': userId,
      'permission': permission,
    });
  }

  Future<void> unshareTrip(String tripId, String userId) async {
    await _api.delete('/trips/$tripId/share/$userId');
  }
}