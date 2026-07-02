import 'package:flutter/material.dart';
import '../services/life_service.dart';
import '../models/life_models.dart';

class LifeProvider extends ChangeNotifier {
  final LifeService _service;

  LifeProvider(this._service);

  bool _loading = false;
  String? _error;

  TimelineData? _timeline;
  JourneyData? _journey;
  AchievementData? _achievements;
  WrappedData? _wrapped;
  IdentityData? _identity;
  FutureLetter? _futureLetter;
  List<FinancialMemory> _memories = [];
  List<Dream> _dreams = [];
  List<Challenge> _challenges = [];

  bool get loading => _loading;
  String? get error => _error;
  TimelineData? get timeline => _timeline;
  JourneyData? get journey => _journey;
  AchievementData? get achievements => _achievements;
  WrappedData? get wrapped => _wrapped;
  IdentityData? get identity => _identity;
  FutureLetter? get futureLetter => _futureLetter;
  List<FinancialMemory> get memories => _memories;
  List<Dream> get dreams => _dreams;
  List<Challenge> get challenges => _challenges;

  int get unlockedBadgeCount => _achievements?.unlocked ?? 0;
  bool get hasActiveChallenges => _challenges.any((c) => c.isActive);
  bool get hasDreams => _dreams.isNotEmpty;

  void _setLoading() {
    _loading = true;
    _error = null;
    notifyListeners();
  }

  void _setError(dynamic e) {
    _loading = false;
    _error = e.toString();
    notifyListeners();
  }

  Future<void> loadAll() async {
    _setLoading();
    try {
      await Future.wait([
        loadTimeline(silent: true),
        loadJourney(silent: true),
        loadAchievements(silent: true),
        loadWrapped(silent: true),
        loadIdentity(silent: true),
        loadFutureLetter(silent: true),
        loadMemories(silent: true),
        loadDreams(silent: true),
        loadChallenges(silent: true),
      ]);
      _loading = false;
      notifyListeners();
    } catch (e) {
      _setError(e);
    }
  }

  Future<void> loadTimeline({int? year, bool silent = false}) async {
    if (!silent) _setLoading();
    try {
      _timeline = await _service.getTimeline(year: year);
      if (!silent) { _loading = false; notifyListeners(); }
    } catch (e) { if (!silent) _setError(e); }
  }

  Future<void> loadJourney({bool silent = false}) async {
    if (!silent) _setLoading();
    try {
      _journey = await _service.getJourney();
      if (!silent) { _loading = false; notifyListeners(); }
    } catch (e) { if (!silent) _setError(e); }
  }

  Future<void> loadAchievements({bool silent = false}) async {
    if (!silent) _setLoading();
    try {
      _achievements = await _service.getAchievements();
      if (!silent) { _loading = false; notifyListeners(); }
    } catch (e) { if (!silent) _setError(e); }
  }

  Future<void> loadWrapped({int? year, bool silent = false}) async {
    if (!silent) _setLoading();
    try {
      _wrapped = await _service.getWrapped(year: year);
      if (!silent) { _loading = false; notifyListeners(); }
    } catch (e) { if (!silent) _setError(e); }
  }

  Future<void> loadIdentity({bool silent = false}) async {
    if (!silent) _setLoading();
    try {
      _identity = await _service.getIdentity();
      if (!silent) { _loading = false; notifyListeners(); }
    } catch (e) { if (!silent) _setError(e); }
  }

  Future<void> loadFutureLetter({bool silent = false}) async {
    if (!silent) _setLoading();
    try {
      _futureLetter = await _service.getFutureLetter();
      if (!silent) { _loading = false; notifyListeners(); }
    } catch (e) { if (!silent) _setError(e); }
  }

  Future<void> generateFutureLetter() async {
    _setLoading();
    try {
      _futureLetter = await _service.generateFutureLetter();
      _loading = false;
      notifyListeners();
    } catch (e) { _setError(e); }
  }

  Future<void> loadMemories({bool silent = false}) async {
    if (!silent) _setLoading();
    try {
      _memories = await _service.getMemories();
      if (!silent) { _loading = false; notifyListeners(); }
    } catch (e) { if (!silent) _setError(e); }
  }

  Future<void> createMemory(Map<String, dynamic> body) async {
    try {
      final mem = await _service.createMemory(body);
      _memories.insert(0, mem);
      notifyListeners();
    } catch (e) { _setError(e); }
  }

  Future<void> loadDreams({bool silent = false}) async {
    if (!silent) _setLoading();
    try {
      _dreams = await _service.getDreams();
      if (!silent) { _loading = false; notifyListeners(); }
    } catch (e) { if (!silent) _setError(e); }
  }

  Future<void> createDream(Map<String, dynamic> body) async {
    try {
      final dream = await _service.createDream(body);
      _dreams.add(dream);
      notifyListeners();
    } catch (e) { _setError(e); }
  }

  Future<void> updateDream(int id, Map<String, dynamic> body) async {
    try {
      final dream = await _service.updateDream(id, body);
      final idx = _dreams.indexWhere((d) => d.id == id);
      if (idx >= 0) _dreams[idx] = dream;
      notifyListeners();
    } catch (e) { _setError(e); }
  }

  Future<void> deleteDream(int id) async {
    try {
      await _service.deleteDream(id);
      _dreams.removeWhere((d) => d.id == id);
      notifyListeners();
    } catch (e) { _setError(e); }
  }

  Future<void> loadChallenges({bool silent = false}) async {
    if (!silent) _setLoading();
    try {
      _challenges = await _service.getChallenges();
      if (!silent) { _loading = false; notifyListeners(); }
    } catch (e) { if (!silent) _setError(e); }
  }

  Future<void> joinChallenge(Map<String, dynamic> body) async {
    try {
      final challenge = await _service.joinChallenge(body);
      _challenges.add(challenge);
      notifyListeners();
    } catch (e) { _setError(e); }
  }

  Future<void> updateChallengeProgress(int id, double progress) async {
    try {
      final challenge = await _service.updateChallengeProgress(id, progress);
      final idx = _challenges.indexWhere((c) => c.id == id);
      if (idx >= 0) _challenges[idx] = challenge;
      notifyListeners();
    } catch (e) { _setError(e); }
  }
}
