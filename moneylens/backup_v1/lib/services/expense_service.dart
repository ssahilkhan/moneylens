import 'api_service.dart';
import '../models/expense.dart';

class ExpenseService {
  final ApiService _api = ApiService();

  Future<List<Expense>> getExpenses() async {
    final res = await _api.get('/expenses');
    final list = res['expenses'] as List;
    return list.map((e) => Expense.fromJson(e)).toList();
  }

  Future<Expense> addExpense(Expense expense) async {
    final res = await _api.post('/expenses', expense.toJson());
    return Expense.fromJson(res['expense']);
  }

  Future<Expense> updateExpense(Expense expense) async {
    final res = await _api.put('/expenses/${expense.id}', expense.toJson());
    return Expense.fromJson(res['expense']);
  }

  Future<void> deleteExpense(String id) async {
    await _api.delete('/expenses/$id');
  }

  Future<List<Expense>> getExpensesByMonth(int year, int month) async {
    final res = await _api.get('/expenses/month/$year/$month');
    final list = res['expenses'] as List;
    return list.map((e) => Expense.fromJson(e)).toList();
  }
}
