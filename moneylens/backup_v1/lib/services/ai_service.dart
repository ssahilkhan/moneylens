import 'api_service.dart';
import '../models/expense.dart';

class AiService {
  final ApiService _api = ApiService();

  Future<String> categorizeExpense(String note, double amount) async {
    try {
      final res = await _api.post('/ai/categorize', {
        'note': note,
        'amount': amount,
      });
      return res['category'] ?? 'Other';
    } catch (_) {
      return 'Other';
    }
  }

  Future<String> analyzeSpending(List<Expense> expenses) async {
    try {
      final res = await _api.post('/ai/analyze', {});
      return res['insight'] ?? 'Keep tracking your expenses to get insights.';
    } catch (_) {
      return 'Unable to analyze right now. Try again later.';
    }
  }

  Future<String> chatWithMoney(String message, List<Expense> expenses) async {
    try {
      final res = await _api.post('/ai/chat', {'message': message});
      return res['reply'] ?? 'I can help you understand your spending better.';
    } catch (_) {
      return 'AI chat is temporarily unavailable. Try again later.';
    }
  }

  Future<String> analyzeReceipt(String extractedText) async {
    try {
      final res = await _api.post('/ai/receipt', {'text': extractedText});
      return res.toString();
    } catch (_) {
      return '{}';
    }
  }

  Future<String> getGoalInsight(String title, double target, double current, int? remainingMonths) async {
    try {
      final res = await _api.post('/ai/categorize', {
        'note': 'Goal: $title, Target: ₹$target, Saved: ₹$current, Remaining: ${remainingMonths ?? 0} months',
        'amount': target,
      });
      return res['category'] ?? 'Keep saving toward your goal!';
    } catch (_) {
      return 'Keep saving toward your goal!';
    }
  }
}