import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config/constants.dart';

class ApiService {
  static final ApiService _instance = ApiService._();
  factory ApiService() => _instance;
  ApiService._();

  String? _token;

  Future<String?> get token async {
    if (_token != null) return _token;
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString('auth_token');
    return _token;
  }

  Future<void> setToken(String t) async {
    _token = t;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('auth_token', t);
  }

  Future<void> clearToken() async {
    _token = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');
  }

  Map<String, String> _headers(String? t) => {
    'Content-Type': 'application/json',
    if (t != null) 'Authorization': 'Bearer $t',
  };

  Future<Map<String, dynamic>> get(String endpoint) async {
    final t = await token;
    final res = await http.get(
      Uri.parse('${AppConstants.apiBaseUrl}$endpoint'),
      headers: _headers(t),
    );
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return jsonDecode(res.body);
    }
    throw ApiException(res.statusCode, res.body);
  }

  Future<Map<String, dynamic>> post(String endpoint, Map<String, dynamic> body) async {
    final t = await token;
    final res = await http.post(
      Uri.parse('${AppConstants.apiBaseUrl}$endpoint'),
      headers: _headers(t),
      body: jsonEncode(body),
    );
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return jsonDecode(res.body);
    }
    throw ApiException(res.statusCode, res.body);
  }

  Future<Map<String, dynamic>> put(String endpoint, Map<String, dynamic> body) async {
    final t = await token;
    final res = await http.put(
      Uri.parse('${AppConstants.apiBaseUrl}$endpoint'),
      headers: _headers(t),
      body: jsonEncode(body),
    );
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return jsonDecode(res.body);
    }
    throw ApiException(res.statusCode, res.body);
  }

  Future<Map<String, dynamic>> delete(String endpoint) async {
    final t = await token;
    final res = await http.delete(
      Uri.parse('${AppConstants.apiBaseUrl}$endpoint'),
      headers: _headers(t),
    );
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return jsonDecode(res.body);
    }
    throw ApiException(res.statusCode, res.body);
  }
}

class ApiException implements Exception {
  final int statusCode;
  final String body;
  ApiException(this.statusCode, this.body);

  String get message {
    try {
      final decoded = jsonDecode(body);
      return decoded['error'] ?? body;
    } catch (_) {
      return body;
    }
  }

  @override
  String toString() => message;
}
