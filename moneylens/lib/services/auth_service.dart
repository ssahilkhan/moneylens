import 'package:google_sign_in/google_sign_in.dart';
import 'api_service.dart';
import '../models/user.dart';

class AuthService {
  final ApiService _api = ApiService();
  final GoogleSignIn _googleSignIn = GoogleSignIn(
    serverClientId: '584999991716-uaglqd21s85kdugp9jpoh6k1s0pite0b.apps.googleusercontent.com',
  );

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

  Future<AppUser> loginWithGoogle() async {
    final googleUser = await _googleSignIn.signIn();
    if (googleUser == null) throw Exception('Google sign-in cancelled');

    final googleAuth = await googleUser.authentication;
    if (googleAuth.idToken == null) throw Exception('No ID token from Google');

    final res = await _api.post('/auth/google', {
      'idToken': googleAuth.idToken,
    });
    await _api.setToken(res['token']);
    return AppUser.fromJson(res['user']);
  }

  Future<void> logout() async {
    await _api.clearToken();
    await _googleSignIn.signOut();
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

  Future<void> deleteAccount(String password) async {
    await _api.post('/auth/delete-account', {'password': password});
    await _api.clearToken();
    await _googleSignIn.signOut();
  }
}