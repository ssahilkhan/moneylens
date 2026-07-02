import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'api_service.dart';
import '../config/constants.dart';

class ReportTemplate {
  final String id;
  final String name;
  final List<Map<String, dynamic>> sections;
  final Map<String, dynamic>? config;
  final String createdAt;

  ReportTemplate({
    required this.id,
    required this.name,
    required this.sections,
    this.config,
    required this.createdAt,
  });

  factory ReportTemplate.fromJson(Map<String, dynamic> json) => ReportTemplate(
    id: json['id'] ?? '',
    name: json['name'] ?? '',
    sections: List<Map<String, dynamic>>.from(json['sections'] ?? []),
    config: json['config'],
    createdAt: json['createdAt'] ?? '',
  );

  Map<String, dynamic> toJson() => {
    'id': id, 'name': name, 'sections': sections,
    'config': config, 'createdAt': createdAt,
  };
}

class PdfService {
  final ApiService _api = ApiService();

  Future<String> _downloadPdf(String endpoint, String filename, {Map<String, String>? queryParams, Map<String, dynamic>? body}) async {
    final token = await _api.token;
    var uri = Uri.parse('${AppConstants.apiBaseUrl}/pdf$endpoint');
    if (queryParams != null && queryParams.isNotEmpty) {
      uri = uri.replace(queryParameters: queryParams);
    }
    final headers = {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };

    late http.Response response;
    if (body != null) {
      response = await http.post(uri, headers: headers, body: jsonEncode(body));
    } else {
      response = await http.get(uri, headers: headers);
    }

    if (response.statusCode != 200) {
      throw Exception('Failed to download PDF: ${response.statusCode}');
    }

    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/$filename');
    await file.writeAsBytes(response.bodyBytes);
    return file.path;
  }

  Future<Uint8List> fetchPdfBytes(String endpoint, {Map<String, String>? queryParams, Map<String, dynamic>? body}) async {
    final token = await _api.token;
    var uri = Uri.parse('${AppConstants.apiBaseUrl}/pdf$endpoint');
    if (queryParams != null && queryParams.isNotEmpty) {
      uri = uri.replace(queryParameters: queryParams);
    }
    final headers = {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };

    late http.Response response;
    if (body != null) {
      response = await http.post(uri, headers: headers, body: jsonEncode(body));
    } else {
      response = await http.get(uri, headers: headers);
    }

    if (response.statusCode != 200) {
      throw Exception('Failed to fetch PDF: ${response.statusCode}');
    }

    return response.bodyBytes;
  }

  Future<Uint8List> fetchIncomeReportBytes() => fetchPdfBytes('/income');

  Future<void> sharePdf(String filePath) async {
    await SharePlus.instance.share(
      ShareParams(files: [XFile(filePath)], text: 'MoneyLens Report'),
    );
  }

  Future<void> downloadAndShare(String endpoint, String filename, {Map<String, String>? queryParams, Map<String, dynamic>? body}) async {
    final path = await _downloadPdf(endpoint, filename, queryParams: queryParams, body: body);
    await sharePdf(path);
    await _addToRecent(filename, endpoint);
  }

  Future<void> _addToRecent(String filename, String endpoint) async {
    final prefs = await SharedPreferences.getInstance();
    final recent = prefs.getStringList('report_history') ?? [];
    recent.insert(0, '${DateTime.now().toIso8601String()}||$filename||$endpoint');
    await prefs.setStringList('report_history', recent.take(20).toList());
  }

  Future<List<Map<String, String>>> getRecentReports() async {
    final prefs = await SharedPreferences.getInstance();
    final recent = prefs.getStringList('report_history') ?? [];
    return recent.map((e) {
      final parts = e.split('||');
      return {'date': parts[0], 'filename': parts.length > 1 ? parts[1] : '', 'endpoint': parts.length > 2 ? parts[2] : ''};
    }).toList();
  }

  Future<List<Map<String, dynamic>>> getFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    final json = prefs.getString('report_favorites');
    if (json == null) return [];
    return List<Map<String, dynamic>>.from(jsonDecode(json));
  }

  Future<void> saveFavorite(String title, String endpoint, Map<String, String> params) async {
    final prefs = await SharedPreferences.getInstance();
    final favorites = await getFavorites();
    favorites.add({'title': title, 'endpoint': endpoint, 'params': params, 'savedAt': DateTime.now().toIso8601String()});
    await prefs.setString('report_favorites', jsonEncode(favorites));
  }

  Future<void> removeFavorite(int index) async {
    final prefs = await SharedPreferences.getInstance();
    final favorites = await getFavorites();
    if (index < favorites.length) {
      favorites.removeAt(index);
      await prefs.setString('report_favorites', jsonEncode(favorites));
    }
  }

  Future<List<Map<String, dynamic>>> getScheduledReports() async {
    final prefs = await SharedPreferences.getInstance();
    final json = prefs.getString('scheduled_reports');
    if (json == null) return [];
    return List<Map<String, dynamic>>.from(jsonDecode(json));
  }

  Future<void> saveScheduledReport(Map<String, dynamic> config) async {
    final prefs = await SharedPreferences.getInstance();
    final reports = await getScheduledReports();
    config['id'] = DateTime.now().millisecondsSinceEpoch.toString();
    reports.add(config);
    await prefs.setString('scheduled_reports', jsonEncode(reports));
  }

  Future<void> removeScheduledReport(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final reports = await getScheduledReports();
    reports.removeWhere((r) => r['id'] == id);
    await prefs.setString('scheduled_reports', jsonEncode(reports));
  }

  Future<void> monthlyReport(int year, int month) async {
    await downloadAndShare('/monthly', 'Monthly_${year}_${month.toString().padLeft(2, '0')}.pdf',
      queryParams: {'year': '$year', 'month': '$month'});
  }

  Future<void> transactionReport({int? year, int? month, String? category, String? beneficiary}) async {
    final params = <String, String>{};
    if (year != null) params['year'] = '$year';
    if (month != null) params['month'] = '$month';
    if (category != null) params['category'] = category;
    if (beneficiary != null) params['beneficiary'] = beneficiary;
    await downloadAndShare('/transactions', 'Transactions.pdf', queryParams: params);
  }

  Future<void> incomeReport() async {
    await downloadAndShare('/income', 'Income_History.pdf');
  }

  Future<void> annualReport(int year) async {
    await downloadAndShare('/annual/$year', 'Annual_$year.pdf');
  }

  Future<void> aiReview(int year, int month) async {
    await downloadAndShare('/ai-review', 'AI_Review_${year}_${month.toString().padLeft(2, '0')}.pdf',
      queryParams: {'year': '$year', 'month': '$month'});
  }

  Future<void> goalReport(String goalId) async {
    await downloadAndShare('/goal/$goalId', 'Goal_$goalId.pdf');
  }

  Future<void> investmentReport() async {
    await downloadAndShare('/investments', 'Investments.pdf');
  }

  Future<void> tripReport(String tripId) async {
    await downloadAndShare('/trip/$tripId', 'Trip_$tripId.pdf');
  }

  Future<void> familyReport(String memberId, {int? year, int? month}) async {
    final params = <String, String>{};
    if (year != null) params['year'] = '$year';
    if (month != null) params['month'] = '$month';
    await downloadAndShare('/family/$memberId', 'Family_$memberId.pdf', queryParams: params);
  }

  Future<void> emergencyFundReport() async {
    await downloadAndShare('/emergency-fund', 'Emergency_Fund.pdf');
  }

  Future<void> expenseCategoryReport(String category, {int? year, int? month}) async {
    final params = <String, String>{};
    if (year != null) params['year'] = '$year';
    if (month != null) params['month'] = '$month';
    await downloadAndShare('/expense-category/${Uri.encodeComponent(category)}', 'Category_$category.pdf', queryParams: params);
  }

  Future<void> incomeSourceReport(String sourceId, {int? year, int? month}) async {
    final params = <String, String>{};
    if (year != null) params['year'] = '$year';
    if (month != null) params['month'] = '$month';
    await downloadAndShare('/income-source/${Uri.encodeComponent(sourceId)}', 'IncomeSource_$sourceId.pdf', queryParams: params);
  }

  Future<void> customReport(String title, List<Map<String, dynamic>> sections, {int? year, int? month}) async {
    final body = <String, dynamic>{
      'title': title, 'sections': sections,
      if (year != null) 'year': year,
      if (month != null) 'month': month,
    };
    await downloadAndShare('/custom-report', 'Custom_${title.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '_')}.pdf', body: body);
  }

  Future<List<ReportTemplate>> getTemplates() async {
    final token = await _api.token;
    final uri = Uri.parse('${AppConstants.apiBaseUrl}/pdf/templates');
    final response = await http.get(uri, headers: {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    });
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return (data['templates'] as List).map((e) => ReportTemplate.fromJson(e)).toList();
    }
    return [];
  }

  Future<void> saveTemplate(String name, List<Map<String, dynamic>> sections, {Map<String, dynamic>? config}) async {
    final token = await _api.token;
    final uri = Uri.parse('${AppConstants.apiBaseUrl}/pdf/templates');
    await http.post(uri, headers: {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    }, body: jsonEncode({'name': name, 'sections': sections, 'config': config}));
  }

  Future<void> deleteTemplate(String id) async {
    final token = await _api.token;
    final uri = Uri.parse('${AppConstants.apiBaseUrl}/pdf/templates/$id');
    await http.delete(uri, headers: {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    });
  }
}
