import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../constants/api_constants.dart';
import '../storage/secure_storage.dart';
import '../utils/app_logger.dart';

final dioProvider = Provider<Dio>((ref) {
  final dio = Dio(BaseOptions(
    baseUrl: ApiConstants.baseUrl,
    connectTimeout: const Duration(seconds: 15),
    receiveTimeout: const Duration(seconds: 15),
    headers: {'Content-Type': 'application/json'},
  ));

  final storage = ref.read(secureStorageProvider);

  dio.interceptors.add(InterceptorsWrapper(
    onRequest: (options, handler) async {
      final token = await storage.getToken();
      if (token != null) {
        options.headers['Authorization'] = 'Bearer $token';
      }
      AppLogger.info(
        'HTTP',
        '→ ${options.method} ${options.uri} body=${_redact(options.data)}',
      );
      return handler.next(options);
    },
    onResponse: (response, handler) {
      AppLogger.info(
        'HTTP',
        '← ${response.statusCode} ${response.requestOptions.uri}',
      );
      return handler.next(response);
    },
    onError: (error, handler) {
      AppLogger.error(
        'HTTP',
        '✗ ${error.requestOptions.method} ${error.requestOptions.uri} '
            '(${error.type}) status=${error.response?.statusCode} '
            'body=${error.response?.data}',
        error,
      );
      return handler.next(error);
    },
  ));

  return dio;
});

/// Strip passwords from logged request bodies.
Object? _redact(Object? data) {
  if (data is Map) {
    return {
      for (final e in data.entries)
        e.key: e.key.toString().toLowerCase().contains('password')
            ? '***'
            : e.value,
    };
  }
  return data;
}

final apiClientProvider = Provider<ApiClient>((ref) {
  return ApiClient(ref.read(dioProvider));
});

class ApiClient {
  final Dio _dio;

  ApiClient(this._dio);

  Future<T> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    required T Function(dynamic data) fromJson,
  }) =>
      _run(() async {
        final response =
            await _dio.get(path, queryParameters: queryParameters);
        _assertSuccess(response.data);
        return fromJson(response.data['data']);
      });

  Future<T> post<T>(
    String path, {
    dynamic body,
    required T Function(dynamic data) fromJson,
  }) =>
      _run(() async {
        final response = await _dio.post(path, data: body);
        _assertSuccess(response.data);
        return fromJson(response.data['data']);
      });

  Future<T> put<T>(
    String path, {
    dynamic body,
    required T Function(dynamic data) fromJson,
  }) =>
      _run(() async {
        final response = await _dio.put(path, data: body);
        _assertSuccess(response.data);
        return fromJson(response.data['data']);
      });

  Future<T> delete<T>(
    String path, {
    required T Function(dynamic data) fromJson,
  }) =>
      _run(() async {
        final response = await _dio.delete(path);
        _assertSuccess(response.data);
        return fromJson(response.data['data']);
      });

  /// Convert transport-level failures into user-readable [ApiException]s
  /// instead of leaking raw DioException dumps to the UI.
  Future<T> _run<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on ApiException {
      rethrow;
    } on DioException catch (e) {
      throw ApiException(_friendlyMessage(e));
    }
  }

  String _friendlyMessage(DioException e) {
    // Server replied with our { success:false, error } envelope.
    final data = e.response?.data;
    if (data is Map && data['error'] != null) {
      return data['error'].toString();
    }
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.sendTimeout:
        return 'Server timed out. Is the backend running at '
            '${ApiConstants.baseUrl}?';
      case DioExceptionType.connectionError:
        return 'Cannot reach the server at ${ApiConstants.baseUrl}. '
            'Check that the backend is running and the device can reach it.';
      case DioExceptionType.badResponse:
        return 'Server error (${e.response?.statusCode}).';
      default:
        return e.message ?? 'Network error';
    }
  }

  void _assertSuccess(dynamic data) {
    if (data is Map && data['success'] != true) {
      throw ApiException(data['error']?.toString() ?? 'Request failed');
    }
  }
}

class ApiException implements Exception {
  final String message;
  ApiException(this.message);

  @override
  String toString() => message;
}
