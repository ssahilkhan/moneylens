import 'package:flutter/material.dart';
import '../models/investment.dart';
import '../services/investment_service.dart';

class InvestmentProvider extends ChangeNotifier {
  final InvestmentService _investmentService = InvestmentService();

  List<Investment> _investments = [];
  bool _isLoading = false;

  List<Investment> get investments => _investments;
  bool get isLoading => _isLoading;

  double get totalInvested =>
      _investments.fold<double>(0, (s, i) => s + i.amount);

  double get totalReturns =>
      _investments.fold<double>(0, (s, i) => s + (i.returns ?? i.amount));

  double get totalProfit => totalReturns - totalInvested;

  Map<String, double> get allocationByType {
    final map = <String, double>{};
    for (final i in _investments) {
      map.update(i.type, (v) => v + i.amount, ifAbsent: () => i.amount);
    }
    return map;
  }

  Future<void> loadInvestments() async {
    _isLoading = true;
    notifyListeners();
    try {
      _investments = await _investmentService.getInvestments();
    } catch (_) {}
    _isLoading = false;
    notifyListeners();
  }

  Future<void> addInvestment(Investment investment) async {
    try {
      final added = await _investmentService.addInvestment(investment);
      _investments.add(added);
      notifyListeners();
    } catch (e) {
      rethrow;
    }
  }

  Future<void> deleteInvestment(String id) async {
    try {
      await _investmentService.deleteInvestment(id);
      _investments.removeWhere((i) => i.id == id);
      notifyListeners();
    } catch (e) {
      rethrow;
    }
  }
}
