import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/network/api_client.dart';
import '../../core/storage/secure_storage.dart';
import '../../models/user.dart';
import '../../services/auth_service.dart';

final secureStorageProvider = Provider<SecureStorage>((ref) {
  return SecureStorage();
});

final apiClientProvider = Provider<ApiClient>((ref) {
  final secureStorage = ref.watch(secureStorageProvider);
  return ApiClient(secureStorage: secureStorage);
});

final authServiceProvider = Provider<AuthService>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  final secureStorage = ref.watch(secureStorageProvider);
  return AuthService(apiClient: apiClient, secureStorage: secureStorage);
});

enum AuthStatus {
  initial,
  authenticated,
  unauthenticated,
}

class AuthState {
  final AuthStatus status;
  final User? user;
  final String? errorMessage;
  final bool isLoading;

  const AuthState({
    this.status = AuthStatus.initial,
    this.user,
    this.errorMessage,
    this.isLoading = false,
  });

  AuthState copyWith({
    AuthStatus? status,
    User? user,
    String? errorMessage,
    bool? isLoading,
  }) {
    return AuthState(
      status: status ?? this.status,
      user: user ?? this.user,
      errorMessage: errorMessage,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  final AuthService _authService;

  AuthNotifier({
    required AuthService authService,
  })  : _authService = authService,
        super(const AuthState());

  Future<void> checkAuthStatus() async {
    final isLoggedIn = await _authService.isLoggedIn();
    state = state.copyWith(
      status: isLoggedIn ? AuthStatus.authenticated : AuthStatus.unauthenticated,
    );
  }

  Future<void> login(String email, String password) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      await _authService.login(email: email, password: password);
      state = state.copyWith(
        status: AuthStatus.authenticated,
        isLoading: false,
      );
    } catch (e, st) {
      print('[AUTH] login error type=${e.runtimeType} msg=$e\n$st');
      state = state.copyWith(
        isLoading: false,
        errorMessage: _parseError(e),
        status: AuthStatus.unauthenticated,
      );
    }
  }

  Future<void> register(String email, String password, String nickname) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      await _authService.register(
        email: email,
        password: password,
        nickname: nickname,
      );
      state = state.copyWith(
        status: AuthStatus.authenticated,
        isLoading: false,
      );
    } catch (e, st) {
      print('[AUTH] register error type=${e.runtimeType} msg=$e\n$st');
      state = state.copyWith(
        isLoading: false,
        errorMessage: _parseError(e),
        status: AuthStatus.unauthenticated,
      );
    }
  }

  Future<void> logout() async {
    await _authService.logout();
    state = const AuthState(status: AuthStatus.unauthenticated);
  }

  void clearError() {
    state = state.copyWith(errorMessage: null);
  }

  String _parseError(dynamic error) {
    if (error is DioException) {
      final statusCode = error.response?.statusCode;
      final body = error.response?.data;
      final serverMsg = (body is Map && body.containsKey('error'))
          ? body['error'] as String
          : null;

      switch (error.type) {
        case DioExceptionType.connectionError:
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.receiveTimeout:
        case DioExceptionType.sendTimeout:
          return 'Network error. Please check your connection';
        case DioExceptionType.badResponse:
          if (statusCode == 409) return 'This email is already registered';
          if (statusCode == 401) return serverMsg ?? 'Invalid email or password';
          if (statusCode == 400) return serverMsg ?? 'Invalid input';
          return serverMsg ?? 'Server error ($statusCode)';
        case DioExceptionType.cancel:
          return 'Request cancelled';
        case DioExceptionType.badCertificate:
          return 'Connection not secure';
        default:
          return serverMsg ?? 'Something went wrong. Please try again';
      }
    }
    return 'Something went wrong. Please try again';
  }
}

final authProvider =
    StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  final authService = ref.watch(authServiceProvider);
  return AuthNotifier(
    authService: authService,
  );
});
