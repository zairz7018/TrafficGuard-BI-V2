import 'package:dio/dio.dart';

class NetworkException implements Exception {
  final String message;
  final int? statusCode;
  final String? code;

  const NetworkException({
    required this.message,
    this.statusCode,
    this.code,
  });

  factory NetworkException.fromDioError(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return const NetworkException(
          message: 'Délai de connexion dépassé. Vérifiez votre connexion.',
          code: 'TIMEOUT',
        );
      case DioExceptionType.badResponse:
        return NetworkException.fromResponse(error.response);
      case DioExceptionType.connectionError:
        return const NetworkException(
          message: 'Impossible de se connecter au serveur.',
          code: 'CONNECTION_ERROR',
        );
      case DioExceptionType.cancel:
        return const NetworkException(
          message: 'La requête a été annulée.',
          code: 'CANCELLED',
        );
      default:
        return NetworkException(
          message: error.message ?? 'Une erreur inattendue s\'est produite.',
          code: 'UNKNOWN',
        );
    }
  }

  factory NetworkException.fromResponse(Response? response) {
    final statusCode = response?.statusCode;
    final data = response?.data;

    String message = 'Une erreur est survenue.';

    if (data is Map<String, dynamic>) {
      message = data['detail'] as String? ??
          data['message'] as String? ??
          data['error'] as String? ??
          message;
    }

    switch (statusCode) {
      case 400:
        return NetworkException(
          message: message.isNotEmpty ? message : 'Requête invalide.',
          statusCode: statusCode,
          code: 'BAD_REQUEST',
        );
      case 401:
        return NetworkException(
          message: 'Session expirée. Veuillez vous reconnecter.',
          statusCode: statusCode,
          code: 'UNAUTHORIZED',
        );
      case 403:
        return NetworkException(
          message: 'Accès refusé.',
          statusCode: statusCode,
          code: 'FORBIDDEN',
        );
      case 404:
        return NetworkException(
          message: 'Ressource introuvable.',
          statusCode: statusCode,
          code: 'NOT_FOUND',
        );
      case 422:
        return NetworkException(
          message: _extract422Message(data) ?? 'Données invalides.',
          statusCode: statusCode,
          code: 'VALIDATION_ERROR',
        );
      case 500:
        return NetworkException(
          message: 'Erreur interne du serveur.',
          statusCode: statusCode,
          code: 'SERVER_ERROR',
        );
      default:
        return NetworkException(
          message: message,
          statusCode: statusCode,
          code: 'HTTP_ERROR',
        );
    }
  }

  static String? _extract422Message(dynamic data) {
    if (data is Map<String, dynamic> && data['detail'] is List) {
      final details = data['detail'] as List;
      if (details.isNotEmpty) {
        final first = details.first;
        if (first is Map<String, dynamic>) {
          return first['msg'] as String?;
        }
      }
    }
    return null;
  }

  @override
  String toString() => 'NetworkException: $message (code: $code, status: $statusCode)';
}
