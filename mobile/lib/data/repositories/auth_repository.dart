import 'package:shared_preferences/shared_preferences.dart';
import '../../core/network/api_client.dart';
import '../models/user_model.dart';

class AuthSession {
  final UserModel user;
  final String token;

  const AuthSession({required this.user, required this.token});
}

class AuthRepository {
  static const _tokenKey = 'scaleverse_sanctum_token';
  static const _onboardingKey = 'scaleverse_onboarding_seen';
  static const _guestSessionKey = 'scaleverse_guest_session_id';

  final ApiClient apiClient;

  AuthRepository({required this.apiClient});

  Future<bool> hasSeenOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_onboardingKey) ?? false;
  }

  Future<void> markOnboardingSeen() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_onboardingKey, true);
  }

  Future<String?> getSavedToken() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_tokenKey);
    apiClient.setToken(token);
    return token;
  }

  Future<void> _saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
    apiClient.setToken(token);
  }

  Future<void> _clearToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    apiClient.setToken(null);
  }

  Future<AuthSession> register({
    required String name,
    required String email,
    String? phone,
    required String password,
    required String passwordConfirmation,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final guestSid = prefs.getString(_guestSessionKey);
    final response = await apiClient.post('/auth/register', body: {
      'name': name,
      'email': email,
      if (phone != null && phone.isNotEmpty) 'phone': phone,
      'password': password,
      'password_confirmation': passwordConfirmation,
      'device_name': 'scaleverse-flutter',
      if (guestSid != null && guestSid.isNotEmpty) 'session_id': guestSid,
    });

    final data = response['data'] as Map<String, dynamic>;
    final token = data['token'] as String;
    final user = UserModel.fromJson(data['user'] as Map<String, dynamic>);
    await _saveToken(token);
    return AuthSession(user: user, token: token);
  }

  Future<AuthSession> login({
    required String email,
    required String password,
    bool asAdmin = false,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final guestSid = prefs.getString(_guestSessionKey);
    final endpoint = asAdmin ? '/auth/admin/login' : '/auth/login';
    final response = await apiClient.post(endpoint, body: {
      'email': email,
      'password': password,
      'device_name': asAdmin ? 'scaleverse-admin-app' : 'scaleverse-flutter',
      if (guestSid != null && guestSid.isNotEmpty) 'session_id': guestSid,
    });

    final data = response['data'] as Map<String, dynamic>;
    final token = data['token'] as String;
    final user = UserModel.fromJson(data['user'] as Map<String, dynamic>);
    await _saveToken(token);
    return AuthSession(user: user, token: token);
  }

  Future<UserModel> me() async {
    final response = await apiClient.get('/auth/me');
    return UserModel.fromJson(response['data'] as Map<String, dynamic>);
  }

  Future<String> forgotPassword({required String email}) async {
    final response = await apiClient.post('/auth/forgot-password', body: {
      'email': email,
    });
    return response['message'] as String? ?? 'Password reset requested.';
  }

  Future<void> logout() async {
    try {
      await apiClient.post('/auth/logout');
    } finally {
      await _clearToken();
    }
  }
}
