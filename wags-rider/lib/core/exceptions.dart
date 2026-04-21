import 'package:freezed_annotation/freezed_annotation.dart';

part 'exceptions.freezed.dart';

@freezed
class AppException with _$AppException implements Exception {
  const factory AppException.network(String message) = _NetworkException;
  const factory AppException.authentication(String message) = _AuthenticationException;
  const factory AppException.authorization(String message) = _AuthorizationException;
  const factory AppException.validation(String message) = _ValidationException;
  const factory AppException.notFound(String message) = _NotFoundException;
  const factory AppException.server(String message) = _ServerException;
  const factory AppException.unknown(String message) = _UnknownException;

  @override
  String toString() => when(
    network: (msg) => 'Network Error: $msg',
    authentication: (msg) => 'Authentication Error: $msg',
    authorization: (msg) => 'Authorization Error: $msg',
    validation: (msg) => 'Validation Error: $msg',
    notFound: (msg) => 'Not Found Error: $msg',
    server: (msg) => 'Server Error: $msg',
    unknown: (msg) => 'Unknown Error: $msg',
  );
}

class AppFailure {
  final String message;
  final String? code;

  AppFailure({required this.message, this.code});

  @override
  String toString() => message;
}
