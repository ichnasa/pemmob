import 'package:dio/dio.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;

  ApiException(this.message, {this.statusCode});

  factory ApiException.fromDio(DioException e) {
    return switch (e.type) {
      DioExceptionType.connectionTimeout ||
      DioExceptionType.sendTimeout ||
      DioExceptionType.receiveTimeout ||
      DioExceptionType.transformTimeout =>
        ApiException('Koneksi lambat. Server tidak merespons tepat waktu.'),
      DioExceptionType.connectionError =>
        ApiException('Tidak ada koneksi ke server. Periksa jaringan Anda.'),
      DioExceptionType.badCertificate =>
        ApiException('Sertifikat keamanan server tidak valid.'),
      DioExceptionType.cancel => ApiException('Permintaan dibatalkan.'),
      DioExceptionType.badResponse => _fromResponse(e.response),
      DioExceptionType.unknown =>
        ApiException('Terjadi kesalahan tak terduga: ${e.message ?? '-'}'),
    };
  }

  static ApiException _fromResponse(Response<dynamic>? response) {
    final code = response?.statusCode;
    final serverMessage = _extractServerMessage(response?.data);

    final message = switch (code) {
      400 => serverMessage ?? 'Permintaan tidak valid.',
      401 => serverMessage ?? 'Sesi berakhir atau kredensial salah.',
      403 => serverMessage ?? 'Anda tidak memiliki izin untuk aksi ini.',
      404 => serverMessage ?? 'Data atau endpoint tidak ditemukan.',
      final c? when c >= 500 => 'Server sedang bermasalah ($c).',
      _ => serverMessage ?? 'Gagal memproses permintaan (kode ${code ?? '-'}).',
    };
    return ApiException(message.trim(), statusCode: code);
  }

  static String? _extractServerMessage(dynamic data) {
    if (data is! Map) return null;
    final errors = data['errors'];
    if (errors is Map && errors.isNotEmpty) {
      final nonEmpty = errors.values
          .map((v) => v.toString().trim())
          .where((v) => v.isNotEmpty);
      if (nonEmpty.isNotEmpty) return nonEmpty.first;
    }
    if (errors is List && errors.isNotEmpty) {
      return errors.first.toString();
    }
    final msg = data['message'];
    return msg is String && msg.isNotEmpty ? msg : null;
  }

  @override
  String toString() => message;
}
