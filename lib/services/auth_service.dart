import '../core/network/api_client.dart';
import '../core/network/api_endpoints.dart';
import '../core/storage/secure_storage.dart';

class AuthService {
  final ApiClient _apiClient;
  final SecureStorage _secureStorage;

  AuthService({
    required ApiClient apiClient,
    required SecureStorage secureStorage,
  })  : _apiClient = apiClient,
        _secureStorage = secureStorage;

  Future<void> register({
    required String email,
    required String password,
    required String nickname,
  }) async {
    final response = await _apiClient.post(
      ApiEndpoints.register,
      data: {
        'email': email,
        'password': password,
        'nickname': nickname,
      },
    );

    await _saveTokenFromResponse(response.data);
  }

  Future<void> login({
    required String email,
    required String password,
  }) async {
    final response = await _apiClient.post(
      ApiEndpoints.login,
      data: {
        'email': email,
        'password': password,
      },
    );

    await _saveTokenFromResponse(response.data);
  }

  Future<void> logout() async {
    try {
      await _apiClient.post(ApiEndpoints.logout);
    } catch (_) {}
    await _secureStorage.clearTokens();
  }

  Future<bool> isLoggedIn() async {
    return _secureStorage.hasValidToken();
  }

  Future<void> _saveTokenFromResponse(Map<String, dynamic> data) async {
    await _secureStorage.saveTokens(
      accessToken: data['accessToken'] as String,
      refreshToken: data['refreshToken'] as String,
      expiresAt: DateTime.parse(data['expiresAt'] as String),
    );
  }
}
