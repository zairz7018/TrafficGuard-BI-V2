import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/api_constants.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/network/network_exception.dart';
import '../models/auth_response_model.dart';
import '../models/user_model.dart';

final authApiServiceProvider = Provider<AuthApiService>((ref) {
  return AuthApiService(ref.read(dioClientProvider));
});

class AuthApiService {
  final DioClient _client;
  AuthApiService(this._client);

  Future<AuthResponseModel> login(String email, String password) async {
    try {
      final response = await _client.post(
        ApiConstants.login,
        data: {'email': email, 'mot_de_passe': password},
        options: Options(contentType: Headers.jsonContentType),
      );
      return AuthResponseModel.fromJson(
          response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw NetworkException.fromDioError(e);
    }
  }

  Future<void> logout() async {
    try {
      await _client.post(ApiConstants.logout);
    } on DioException catch (e) {
      throw NetworkException.fromDioError(e);
    }
  }

  Future<UserModel> getMe() async {
    try {
      final response = await _client.get(ApiConstants.me);
      debugPrint('=== ME RAW: ${response.data}');
      return UserModel.fromJson(_adapt(response.data));
    } on DioException catch (e) {
      throw NetworkException.fromDioError(e);
    }
  }

  static Map<String, dynamic> _adapt(dynamic raw) {
    final m = Map<String, dynamic>.from(raw as Map);
    final nom = m['nom'] as String? ?? '';
    final prenom = m['prenom'] as String? ?? '';
    final combinedName = [prenom, nom].where((s) => s.isNotEmpty).join(' ');
    return {
      'id': m['id']?.toString() ?? '',
      'email': m['email'] as String? ?? '',
      'fullName': combinedName.isNotEmpty
          ? combinedName
          : (m['fullName'] as String? ??
              m['full_name'] as String? ??
              m['nom_complet'] as String? ??
              m['email'] as String? ??
              ''),
      'role': m['role'] as String? ?? '',
      'phone': m['telephone'] as String? ?? m['phone'] as String?,
      'avatarUrl': m['avatar_url'] as String? ?? m['avatarUrl'] as String?,
      'isActive': m['actif'] as bool? ?? m['isActive'] as bool? ?? true,
      'createdAt': m['date_creation'] as String? ?? m['created_at'] as String?,
      'lastLoginAt': m['derniere_connexion'] as String? ?? m['last_login_at'] as String?,
    };
  }
}
