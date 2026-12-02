import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 토큰 저장 규칙을 인증 흐름에서 분리합니다. 테스트에서는 메모리 구현으로 바꿔 끼웁니다.
abstract interface class TokenStorage {
  Future<void> saveAccessToken(String token);
  Future<String?> readAccessToken();
  Future<void> deleteAccessToken();
}

/// iOS Keychain / Android Keystore를 사용하는 보안 저장소
class SecureTokenStorage implements TokenStorage {
  SecureTokenStorage(this._storage);

  static const _accessTokenKey = 'movielog.access_token';

  final FlutterSecureStorage _storage;

  @override
  Future<void> saveAccessToken(String token) =>
      _storage.write(key: _accessTokenKey, value: token);

  @override
  Future<String?> readAccessToken() => _storage.read(key: _accessTokenKey);

  @override
  Future<void> deleteAccessToken() => _storage.delete(key: _accessTokenKey);
}

/// (심화) iOS는 앱을 지워도 Keychain 값이 남을 수 있습니다.
/// SharedPreferences는 앱 삭제 시 함께 지워지므로, 최초 실행 flag가 없으면 이전 설치의 보안 저장소를 정리합니다.
Future<void> clearStaleSecureStorageOnFirstInstall({
  FlutterSecureStorage secureStorage = const FlutterSecureStorage(),
  SharedPreferencesAsync? preferences,
}) async {
  const firstInstallKey = 'movielog.install_initialized';
  final prefs = preferences ?? SharedPreferencesAsync();
  final initialized = await prefs.getBool(firstInstallKey) ?? false;
  if (initialized) return;
  await secureStorage.deleteAll();
  await prefs.setBool(firstInstallKey, true);
}
