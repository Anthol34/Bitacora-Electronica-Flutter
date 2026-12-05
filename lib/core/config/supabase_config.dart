import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../errors/app_failure.dart';
import '../storage/secure_local_storage.dart';

/// Configuración e inicialización centralizada del SDK de Supabase.
///
/// Las credenciales se inyectan en tiempo de compilación/ejecución mediante
/// `--dart-define` y nunca se incluyen en el repositorio.
class SupabaseConfig {
  const SupabaseConfig._();

  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const String _anonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
  static const String _publishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
  );

  /// Clave pública del proyecto Supabase proporcionada por `--dart-define`.
  static String get supabaseAnonKey =>
      _anonKey.isNotEmpty ? _anonKey : _publishableKey;

  /// Verifica que la URL y la clave pública hayan sido configuradas.
  static bool get isConfigured {
    final uri = Uri.tryParse(supabaseUrl);
    final hasValidUrl =
        uri != null &&
        (uri.scheme == 'https' || uri.scheme == 'http') &&
        uri.host.isNotEmpty &&
        !supabaseUrl.contains('TU-PROYECTO');
    final hasValidKey =
        supabaseAnonKey.isNotEmpty &&
        !supabaseAnonKey.contains('TU_SUPABASE_ANON_KEY');
    return hasValidUrl && hasValidKey;
  }

  /// Inicializa Supabase utilizando almacenamiento cifrado para la sesión.
  static Future<void> initialize({FlutterSecureStorage? secureStorage}) async {
    if (!isConfigured) {
      throw const AppFailure(
        'Falta configurar SUPABASE_URL y SUPABASE_ANON_KEY mediante --dart-define.',
        code: 'missing_supabase_config',
      );
    }

    final storage = secureStorage ?? SecureLocalStorage.defaultSecureStorage;

    await Supabase.initialize(
      url: supabaseUrl,
      publishableKey: supabaseAnonKey,
      authOptions: FlutterAuthClientOptions(
        localStorage: SecureLocalStorage(storage: storage),
        pkceAsyncStorage: SecureGotrueAsyncStorage(storage: storage),
      ),
    );
  }

  /// Cliente activo de Supabase (solo debe ser consumido por los servicios en `data/`).
  static SupabaseClient get client => Supabase.instance.client;
}
