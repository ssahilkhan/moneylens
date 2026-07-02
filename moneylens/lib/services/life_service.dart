import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/life_models.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LifeService {
  final http.Client client;
  final String baseUrl;

  LifeService({required this.client, required this.baseUrl});

  Future<String> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('auth_token') ?? '';
  }

  Future<Map<String, String>> _headers() async {
    final token = await _getToken();
    return {
      'Content-Type': 'application/json',
      if (token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  Future<TimelineData> getTimeline({int? year}) async {
    final params = <String, String>{};
    if (year != null) params['year'] = year.toString();
    final uri = Uri.parse('$baseUrl/life/timeline').replace(queryParameters: params.isNotEmpty ? params : null);
    final res = await client.get(uri, headers: await _headers());
    if (res.statusCode == 200) return TimelineData.fromJson(jsonDecode(res.body));
    throw Exception('Failed to load timeline: ${res.statusCode}');
  }

  Future<JourneyData> getJourney() async {
    final res = await client.get(Uri.parse('$baseUrl/life/journey'), headers: await _headers());
    if (res.statusCode == 200) return JourneyData.fromJson(jsonDecode(res.body));
    throw Exception('Failed to load journey: ${res.statusCode}');
  }

  Future<AchievementData> getAchievements() async {
    final res = await client.get(Uri.parse('$baseUrl/life/achievements'), headers: await _headers());
    if (res.statusCode == 200) return AchievementData.fromJson(jsonDecode(res.body));
    throw Exception('Failed to load achievements: ${res.statusCode}');
  }

  Future<WrappedData> getWrapped({int? year}) async {
    final params = <String, String>{};
    if (year != null) params['year'] = year.toString();
    final uri = Uri.parse('$baseUrl/life/wrapped').replace(queryParameters: params.isNotEmpty ? params : null);
    final res = await client.get(uri, headers: await _headers());
    if (res.statusCode == 200) return WrappedData.fromJson(jsonDecode(res.body));
    throw Exception('Failed to load wrapped: ${res.statusCode}');
  }

  Future<IdentityData> getIdentity() async {
    final res = await client.get(Uri.parse('$baseUrl/life/identity'), headers: await _headers());
    if (res.statusCode == 200) return IdentityData.fromJson(jsonDecode(res.body));
    throw Exception('Failed to load identity: ${res.statusCode}');
  }

  Future<FutureLetter> getFutureLetter() async {
    final res = await client.get(Uri.parse('$baseUrl/life/future-letter'), headers: await _headers());
    if (res.statusCode == 200) return FutureLetter.fromJson(jsonDecode(res.body));
    throw Exception('Failed to load future letter: ${res.statusCode}');
  }

  Future<FutureLetter> generateFutureLetter() async {
    final res = await client.post(Uri.parse('$baseUrl/life/future-letter/generate'), headers: await _headers());
    if (res.statusCode == 200) return FutureLetter.fromJson(jsonDecode(res.body));
    throw Exception('Failed to generate future letter: ${res.statusCode}');
  }

  Future<List<FinancialMemory>> getMemories() async {
    final res = await client.get(Uri.parse('$baseUrl/life/memories'), headers: await _headers());
    if (res.statusCode == 200) {
      final List data = jsonDecode(res.body);
      return data.map((m) => FinancialMemory.fromJson(m)).toList();
    }
    throw Exception('Failed to load memories: ${res.statusCode}');
  }

  Future<FinancialMemory> createMemory(Map<String, dynamic> body) async {
    final res = await client.post(Uri.parse('$baseUrl/life/memories'), headers: await _headers(), body: jsonEncode(body));
    if (res.statusCode == 200) return FinancialMemory.fromJson(jsonDecode(res.body));
    throw Exception('Failed to create memory: ${res.statusCode}');
  }

  Future<List<Dream>> getDreams() async {
    final res = await client.get(Uri.parse('$baseUrl/life/dreams'), headers: await _headers());
    if (res.statusCode == 200) {
      final List data = jsonDecode(res.body);
      return data.map((d) => Dream.fromJson(d)).toList();
    }
    throw Exception('Failed to load dreams: ${res.statusCode}');
  }

  Future<Dream> createDream(Map<String, dynamic> body) async {
    final res = await client.post(Uri.parse('$baseUrl/life/dreams'), headers: await _headers(), body: jsonEncode(body));
    if (res.statusCode == 201) return Dream.fromJson(jsonDecode(res.body));
    throw Exception('Failed to create dream: ${res.statusCode}');
  }

  Future<Dream> updateDream(int id, Map<String, dynamic> body) async {
    final res = await client.put(Uri.parse('$baseUrl/life/dreams/$id'), headers: await _headers(), body: jsonEncode(body));
    if (res.statusCode == 200) return Dream.fromJson(jsonDecode(res.body));
    throw Exception('Failed to update dream: ${res.statusCode}');
  }

  Future<void> deleteDream(int id) async {
    final res = await client.delete(Uri.parse('$baseUrl/life/dreams/$id'), headers: await _headers());
    if (res.statusCode != 200) throw Exception('Failed to delete dream: ${res.statusCode}');
  }

  Future<List<Challenge>> getChallenges() async {
    final res = await client.get(Uri.parse('$baseUrl/life/challenges'), headers: await _headers());
    if (res.statusCode == 200) {
      final List data = jsonDecode(res.body);
      return data.map((c) => Challenge.fromJson(c)).toList();
    }
    throw Exception('Failed to load challenges: ${res.statusCode}');
  }

  Future<Challenge> joinChallenge(Map<String, dynamic> body) async {
    final res = await client.post(Uri.parse('$baseUrl/life/challenges/join'), headers: await _headers(), body: jsonEncode(body));
    if (res.statusCode == 200) return Challenge.fromJson(jsonDecode(res.body));
    throw Exception('Failed to join challenge: ${res.statusCode}');
  }

  Future<Challenge> updateChallengeProgress(int id, double progress) async {
    final res = await client.put(Uri.parse('$baseUrl/life/challenges/$id/progress'), headers: await _headers(), body: jsonEncode({'progress': progress}));
    if (res.statusCode == 200) return Challenge.fromJson(jsonDecode(res.body));
    throw Exception('Failed to update challenge: ${res.statusCode}');
  }
}
