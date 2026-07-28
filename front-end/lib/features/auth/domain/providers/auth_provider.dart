import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import '../../data/models/user_model.dart';
import '../../data/services/auth_api_service.dart';
import '../../../../core/storage/secure_storage_service.dart';
import '../../../../core/network/network_exception.dart';

part 'auth_provider.freezed.dart';

@freezed
class AuthState with _$AuthState {
  const factory AuthState.initial() = _Initial;
  const factory AuthState.loading() = _Loading;
  const factory AuthState.authenticated(UserModel user) = _Authenticated;
  const factory AuthState.unauthenticated() = _Unauthenticated;
  const factory AuthState.error(String message) = _Error;
}

final authProvider =
    StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(
    ref.read(authApiServiceProvider),
    ref.read(secureStorageProvider),
  );
});

final currentUserProvider = Provider<UserModel?>((ref) {
  return ref.watch(authProvider).mapOrNull(
        authenticated: (s) => s.user,
      );
});

final isAuthenticatedProvider = Provider<bool>((ref) {
  return ref.watch(authProvider) is _Authenticated;
});

class AuthNotifier extends StateNotifier<AuthState> {
  final AuthApiService _service;
  final SecureStorageService _storage;

  AuthNotifier(this._service, this._storage) : super(const AuthState.initial());

  Future<void> checkAuth() async {
    final token = await _storage.getAccessToken();
    if (token == null || token.isEmpty) {
      state = const AuthState.unauthenticated();
      return;
    }

    try {
      // Always refresh from /me so profile edits/backend fixes are picked up
      final user = await _service.getMe();
      await _storage.saveUserData(jsonEncode(user.toJson()));
      state = AuthState.authenticated(user);
    } catch (_) {
      // /me unreachable — fall back to the last cached profile if any
      final savedJson = await _storage.getUserData();
      if (savedJson != null) {
        final user = UserModel.fromJson(
            jsonDecode(savedJson) as Map<String, dynamic>);
        state = AuthState.authenticated(user);
        return;
      }
      await _storage.clearTokens();
      state = const AuthState.unauthenticated();
    }
  }

  Future<bool> login(String email, String password) async {
    state = const AuthState.loading();
    try {
      // Step 1: authenticate and get token
      final response = await _service.login(email, password);
      await _storage.saveAccessToken(response.accessToken);

      // Step 2: fetch full user profile via GET /me
      // The login response only returns { access_token, token_type, role }
      UserModel user;
      try {
        user = await _service.getMe();
      } catch (_) {
        // /me not available — build a minimal user from login response
        user = UserModel(
          id: '',
          email: email,
          fullName: email,
          role: response.role,
        );
      }

      await _storage.saveUserData(jsonEncode(user.toJson()));
      state = AuthState.authenticated(user);
      return true;
    } on NetworkException catch (e) {
      state = AuthState.error(e.message);
      return false;
    } catch (e) {
      state = AuthState.error('Une erreur inattendue est survenue.');
      return false;
    }
  }

  Future<void> logout() async {
    try {
      await _service.logout();
    } catch (_) {}
    await _storage.clearAll();
    state = const AuthState.unauthenticated();
  }
}
