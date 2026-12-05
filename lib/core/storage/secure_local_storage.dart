import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Implementación de [LocalStorage] para Supabase Auth basada en
/// [FlutterSecureStorage], evitando guardar tokens en `shared_preferences`.
class SecureLocalStorage extends LocalStorage {
  SecureLocalStorage({
    FlutterSecureStorage? storage,
    this.persistSessionKey = defaultSessionKey,
  }) : _storage = storage ?? defaultSecureStorage;

  static const String defaultSessionKey = 'bitacora_supabase_session';

  static const FlutterSecureStorage defaultSecureStorage = FlutterSecureStorage(
    aOptions: AndroidOptions(),
  );

  final FlutterSecureStorage _storage;
  final String persistSessionKey;

  @override
  Future<void> initialize() async {}

  @override
  Future<bool> hasAccessToken() async {
    return _storage.containsKey(key: persistSessionKey);
  }

  @override
  Future<String?> accessToken() async {
    return _storage.read(key: persistSessionKey);
  }

  @override
  Future<void> persistSession(String persistSessionString) async {
    await _storage.write(
      key: persistSessionKey,
      value: persistSessionString,
    );
  }

  @override
  Future<void> removePersistedSession() async {
    await _storage.delete(key: persistSessionKey);
  }
}

/// Implementación de [GotrueAsyncStorage] sobre [FlutterSecureStorage] para
/// almacenar también verificadores PKCE fuera de `shared_preferences`.
class SecureGotrueAsyncStorage extends GotrueAsyncStorage {
  SecureGotrueAsyncStorage({FlutterSecureStorage? storage})
    : _storage = storage ?? SecureLocalStorage.defaultSecureStorage;

  final FlutterSecureStorage _storage;

  @override
  Future<String?> getItem({required String key}) async {
    return _storage.read(key: key);
  }

  @override
  Future<void> setItem({required String key, required String value}) async {
    await _storage.write(key: key, value: value);
  }

  @override
  Future<void> removeItem({required String key}) async {
    await _storage.delete(key: key);
  }
}
