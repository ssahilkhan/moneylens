import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'api_service.dart';
import '../config/constants.dart';

class PdfService {
  final ApiService _api = ApiService();

  Future<String> _downloadPdf(String endpoint, String filename) async {
    final token = await _api.token;
    final url = Uri.parse('${AppConstants.apiBaseUrl}/pdf$endpoint');
    final response = await http.get(
      url,
      headers: {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode != 200) {
      throw Exception('Failed to download PDF: ${response.statusCode}');
    }

    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/$filename');
    await file.writeAsBytes(response.bodyBytes);
    return file.path;
  }

  Future<void> sharePdf(String filePath) async {
    await SharePlus.instance.share(
      ShareParams(files: [XFile(filePath)], text: 'MoneyLens Report'),
    );
  }

  Future<void> downloadAndShare(String endpoint, String filename) async {
    final path = await _downloadPdf(endpoint, filename);
    await sharePdf(path);
  }

  Future<void> monthlyExpense(String userId, int year, int month) async {
    await downloadAndShare(
      '/monthly-expense?userId=$userId&year=$year&month=$month',
      'monthly-expense-$year-$month.pdf',
    );
  }

  Future<void> incomeStatement(String userId, int year, int month) async {
    await downloadAndShare(
      '/income-statement?userId=$userId&year=$year&month=$month',
      'income-statement-$year-$month.pdf',
    );
  }

  Future<void> investmentPortfolio(String userId) async {
    await downloadAndShare(
      '/investment-portfolio?userId=$userId',
      'investment-portfolio.pdf',
    );
  }

  Future<void> goalProgress(String userId, String goalId) async {
    await downloadAndShare(
      '/goal-progress?userId=$userId&goalId=$goalId',
      'goal-progress-$goalId.pdf',
    );
  }

  Future<void> tripExpense(String userId, String tripId) async {
    await downloadAndShare(
      '/trip-expense?userId=$userId&tripId=$tripId',
      'trip-expense-$tripId.pdf',
    );
  }

  Future<void> familySpending(String userId) async {
    await downloadAndShare(
      '/family-spending?userId=$userId',
      'family-spending.pdf',
    );
  }

  Future<void> annualFinancial(String userId, int year) async {
    await downloadAndShare(
      '/annual-financial?userId=$userId&year=$year',
      'annual-financial-$year.pdf',
    );
  }

  Future<void> emergencyFund(String userId) async {
    await downloadAndShare(
      '/emergency-fund?userId=$userId',
      'emergency-fund.pdf',
    );
  }
}
