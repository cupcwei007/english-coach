import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/network/api_client.dart';
import '../../core/network/api_endpoints.dart';
import '../../models/user.dart';
import '../auth/auth_provider.dart';

class ProfileState {
  final User? user;
  final bool isLoading;
  final String? errorMessage;

  const ProfileState({
    this.user,
    this.isLoading = false,
    this.errorMessage,
  });

  ProfileState copyWith({
    User? user,
    bool? isLoading,
    String? errorMessage,
  }) {
    return ProfileState(
      user: user ?? this.user,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
    );
  }
}

class ProfileNotifier extends StateNotifier<ProfileState> {
  final ApiClient _apiClient;
  final Ref _ref;

  ProfileNotifier({
    required ApiClient apiClient,
    required Ref ref,
  })  : _apiClient = apiClient,
        _ref = ref,
        super(const ProfileState());

  Future<void> loadUserProfile() async {
    state = state.copyWith(isLoading: true);
    try {
      final response = await _apiClient.get(ApiEndpoints.userMe);
      final user = User.fromJson(response.data as Map<String, dynamic>);
      state = state.copyWith(user: user, isLoading: false);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to load profile',
      );
    }
  }

  Future<void> logout() async {
    await _ref.read(authProvider.notifier).logout();
  }
}

final profileProvider =
    StateNotifierProvider<ProfileNotifier, ProfileState>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return ProfileNotifier(apiClient: apiClient, ref: ref);
});
