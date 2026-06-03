import 'api_service.dart';
import '../models/user.dart';

class AuthService {
  final ApiService _api = ApiService();

  Future<AppUser> register(String name, String email, String password) async {
    final res = await _api.post('/auth/register', {
      'name': name,
      'email': email,
      'password': password,
    });
    await _api.setToken(res['token']);
    return AppUser.fromJson(res['user']);
  }

  Future<AppUser> login(String email, String password) async {
    final res = await _api.post('/auth/login', {
      'email': email,
      'password': password,
    });
    await _api.setToken(res['token']);
    return AppUser.fromJson(res['user']);
  }

  Future<void> logout() async {
    await _api.clearToken();
  }

  Future<AppUser> getProfile() async {
    final res = await _api.get('/auth/profile');
    return AppUser.fromJson(res['user']);
  }

  Future<AppUser> updateProfile(Map<String, dynamic> data) async {
    final res = await _api.put('/auth/profile', data);
    return AppUser.fromJson(res['user']);
  }

  Future<bool> isLoggedIn() async {
    final t = await _api.token;
    return t != null;
  }
}
