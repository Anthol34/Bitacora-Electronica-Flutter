import 'dart:async';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

/// Excepción de dominio unificada para errores de red, autenticación y datos.
class AppFailure implements Exception {
  const AppFailure(this.message, {this.code, this.cause});

  final String message;
  final String? code;
  final Object? cause;

  @override
  String toString() => message;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AppFailure && other.message == message && other.code == code;
  }

  @override
  int get hashCode => Object.hash(message, code);
}

/// Traduce excepciones técnicas de Supabase, HTTP y red a [AppFailure] legibles.
class ExceptionMapper {
  const ExceptionMapper._();

  static AppFailure map(Object error) {
    if (error is AppFailure) return error;

    if (error is SocketException ||
        error is HttpException ||
        error is HandshakeException ||
        _isNetworkError(error)) {
      return AppFailure(
        'No hay conexión a internet. Verifica tu red e intenta nuevamente.',
        code: 'network_error',
        cause: error,
      );
    }

    if (error is TimeoutException) {
      return AppFailure(
        'El servidor tardó demasiado en responder. Intenta nuevamente.',
        code: 'timeout',
        cause: error,
      );
    }

    if (error is AuthRetryableFetchException) {
      return AppFailure(
        'No se pudo conectar con el servicio de autenticación. Revisa tu conexión.',
        code: 'auth_network_error',
        cause: error,
      );
    }

    if (error is AuthException) {
      return _mapAuthException(error);
    }

    if (error is PostgrestException) {
      return _mapPostgrestException(error);
    }

    if (error is FormatException || error is TypeError) {
      return AppFailure(
        'El servidor devolvió datos con un formato inesperado.',
        code: 'format_error',
        cause: error,
      );
    }

    return AppFailure(
      'Ocurrió un problema inesperado. Intenta nuevamente.',
      code: 'unknown',
      cause: error,
    );
  }

  static bool _isNetworkError(Object error) {
    final text = error.toString().toLowerCase();
    return text.contains('clientexception') ||
        text.contains('socketexception') ||
        text.contains('failed host lookup') ||
        text.contains('network is unreachable') ||
        text.contains('connection refused') ||
        text.contains('connection reset');
  }

  static AppFailure _mapAuthException(AuthException error) {
    final normalized = error.message.toLowerCase();
    final code = error.code ?? error.statusCode;

    if (normalized.contains('invalid login credentials') ||
        normalized.contains('invalid_credentials')) {
      return AppFailure(
        'Correo electrónico o contraseña incorrectos.',
        code: code,
        cause: error,
      );
    }

    if (normalized.contains('user already registered') ||
        normalized.contains('already been registered')) {
      return AppFailure(
        'Ya existe una cuenta registrada con este correo electrónico.',
        code: code,
        cause: error,
      );
    }

    if (normalized.contains('email not confirmed')) {
      return AppFailure(
        'Debes confirmar tu correo electrónico antes de iniciar sesión.',
        code: code,
        cause: error,
      );
    }

    if (normalized.contains('password should be at least') ||
        normalized.contains('weak password')) {
      return AppFailure(
        'La contraseña debe tener al menos 6 caracteres.',
        code: code,
        cause: error,
      );
    }

    if (normalized.contains('unable to validate email') ||
        normalized.contains('invalid email')) {
      return AppFailure(
        'El formato del correo electrónico no es válido.',
        code: code,
        cause: error,
      );
    }

    if (normalized.contains('rate limit') ||
        normalized.contains('too many requests') ||
        error.statusCode == '429') {
      return AppFailure(
        'Demasiados intentos. Espera unos momentos e intenta de nuevo.',
        code: code,
        cause: error,
      );
    }

    if (normalized.contains('network') ||
        normalized.contains('socket') ||
        normalized.contains('failed host lookup')) {
      return AppFailure(
        'No hay conexión a internet. Verifica tu red e intenta nuevamente.',
        code: 'network_error',
        cause: error,
      );
    }

    return AppFailure(
      error.message.isNotEmpty
          ? error.message
          : 'No se pudo completar la autenticación.',
      code: code,
      cause: error,
    );
  }

  static AppFailure _mapPostgrestException(PostgrestException error) {
    switch (error.code) {
      case 'P0001':
        // Excepciones de negocio lanzadas por nuestras funciones RPC en PostgreSQL.
        return AppFailure(
          error.message.isNotEmpty
              ? error.message
              : 'No se cumplió una regla de negocio en el servidor.',
          code: error.code,
          cause: error,
        );
      case '23503':
        return AppFailure(
          'No se puede completar la operación porque el registro está vinculado a otros datos.',
          code: error.code,
          cause: error,
        );
      case '23505':
        return AppFailure(
          'Ya existe un registro con esos mismos datos.',
          code: error.code,
          cause: error,
        );
      case '23514':
        return AppFailure(
          'Uno o más campos contienen valores fuera del rango permitido.',
          code: error.code,
          cause: error,
        );
      case '42501':
        return AppFailure(
          'No tienes permisos para esta operación. Inicia sesión nuevamente.',
          code: error.code,
          cause: error,
        );
      case 'PGRST116':
        return AppFailure(
          'No se encontró el registro solicitado.',
          code: error.code,
          cause: error,
        );
      default:
        return AppFailure(
          'No se pudo completar la operación en el servidor remoto.',
          code: error.code,
          cause: error,
        );
    }
  }
}
