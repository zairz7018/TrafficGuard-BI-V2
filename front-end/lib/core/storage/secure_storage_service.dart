import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../constants/app_constants.dart';

final secureStorageProvider = Provider<SecureStorageService>((ref) {
  return SecureStorageService();
});

class SecureStorageService {
  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
    iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
  );

  Future<void> saveAccessToken(String token) =>
      _storage.write(key: AppConstants.accessTokenKey, value: token);

  Future<void> saveRefreshToken(String token) =>
      _storage.write(key: AppConstants.refreshTokenKey, value: token);

  Future<String?> getAccessToken() =>
      _storage.read(key: AppConstants.accessTokenKey);

  Future<String?> getRefreshToken() =>
      _storage.read(key: AppConstants.refreshTokenKey);

  Future<void> saveUserData(String json) =>
      _storage.write(key: AppConstants.userKey, value: json);

  Future<String?> getUserData() =>
      _storage.read(key: AppConstants.userKey);

  Future<void> saveLocale(String locale) =>
      _storage.write(key: AppConstants.localeKey, value: locale);

  Future<String?> getLocale() =>
      _storage.read(key: AppConstants.localeKey);

  Future<void> saveTheme(String theme) =>
      _storage.write(key: AppConstants.themeKey, value: theme);

  Future<String?> getTheme() =>
      _storage.read(key: AppConstants.themeKey);

  Future<void> clearAll() => _storage.deleteAll();

  Future<void> clearTokens() async {
    await _storage.delete(key: AppConstants.accessTokenKey);
    await _storage.delete(key: AppConstants.refreshTokenKey);
  }
}
