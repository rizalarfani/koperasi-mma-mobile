import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import '../../core/errors/api_exception.dart';
import 'api_response.dart';
import '../local/session_storage.dart';
import 'api_constants.dart';

/// File untuk upload multipart (mis. `foto_ktp`, `foto_selfie`, `foto_profil`).
class ApiFile {
  const ApiFile({
    required this.field,
    required this.bytes,
    required this.filename,
  });

  final String field;
  final Uint8List bytes;
  final String filename;

  MediaType get _contentType {
    final ext = filename.split('.').last.toLowerCase();
    return switch (ext) {
      'jpg' || 'jpeg' => MediaType('image', 'jpeg'),
      'png' => MediaType('image', 'png'),
      'pdf' => MediaType('application', 'pdf'),
      _ => MediaType('application', 'octet-stream'),
    };
  }
}

/// Klien HTTP tunggal untuk seluruh API (berbasis paket `http`).
///
/// - Menambahkan `Authorization: Bearer <token>` untuk request `auth: true`.
/// - Saat menerima 401, mencoba `POST /auth/refresh-token` satu kali lalu
///   mengulang request (request dibangun ulang, sehingga aman untuk multipart).
/// - Jika refresh gagal, sesi dihapus dan [onSessionExpired] dipanggil.
/// - Semua kegagalan dilempar sebagai [ApiException].
class ApiClient {
  ApiClient({
    required this.session,
    this.onSessionExpired,
    http.Client? httpClient,
    String? baseUrl,
    this.timeout = const Duration(seconds: 30),
  })  : _http = httpClient ?? http.Client(),
        baseUrl = baseUrl ?? ApiConstants.baseUrl;

  final SessionStorage session;
  final VoidCallback? onSessionExpired;
  final String baseUrl;
  final Duration timeout;
  final http.Client _http;

  Future<bool>? _refreshing;

  // ---------------------------------------------------------------- JSON

  /// [notifyOnExpired] false → saat sesi tidak bisa dipulihkan, hanya melempar
  /// error tanpa memanggil [onSessionExpired] (mis. saat logout / cek sesi awal).
  Future<ApiResponse> get(
    String path, {
    Map<String, dynamic>? query,
    bool auth = true,
    bool notifyOnExpired = true,
  }) =>
      _send(
        auth,
        (headers) => _http.get(_uri(path, query), headers: headers),
        notifyOnExpired: notifyOnExpired,
      );

  Future<ApiResponse> post(
    String path, {
    Object? body,
    bool auth = true,
    bool notifyOnExpired = true,
  }) =>
      _send(
        auth,
        (h) => _http.post(_uri(path), headers: h, body: _encode(body)),
        notifyOnExpired: notifyOnExpired,
      );

  Future<ApiResponse> put(String path, {Object? body, bool auth = true}) =>
      _send(auth, (h) => _http.put(_uri(path), headers: h, body: _encode(body)));

  Future<ApiResponse> patch(String path, {Object? body, bool auth = true}) =>
      _send(auth, (h) => _http.patch(_uri(path), headers: h, body: _encode(body)));

  Future<ApiResponse> delete(String path, {Object? body, bool auth = true}) =>
      _send(auth, (h) => _http.delete(_uri(path), headers: h, body: _encode(body)));

  // ----------------------------------------------------------- Multipart

  /// Kirim `multipart/form-data` (mis. `PATCH /users/me` dengan foto).
  Future<ApiResponse> multipart(
    String method,
    String path, {
    Map<String, String> fields = const {},
    List<ApiFile> files = const [],
    bool auth = true,
  }) {
    return _send(auth, (headers) async {
      // Dibangun ulang pada tiap percobaan: MultipartRequest hanya bisa
      // dikirim sekali.
      final request = http.MultipartRequest(method, _uri(path))
        ..headers.addAll(headers..remove('Content-Type'))
        ..fields.addAll(fields);
      for (final f in files) {
        request.files.add(http.MultipartFile.fromBytes(
          f.field,
          f.bytes,
          filename: f.filename,
          contentType: f._contentType,
        ));
      }
      return http.Response.fromStream(await _http.send(request));
    });
  }

  Future<ApiResponse> postMultipart(
    String path, {
    Map<String, String> fields = const {},
    List<ApiFile> files = const [],
    bool auth = true,
  }) =>
      multipart('POST', path, fields: fields, files: files, auth: auth);

  Future<ApiResponse> patchMultipart(
    String path, {
    Map<String, String> fields = const {},
    List<ApiFile> files = const [],
  }) =>
      multipart('PATCH', path, fields: fields, files: files);

  // ------------------------------------------------------------ Internal

  Uri _uri(String path, [Map<String, dynamic>? query]) {
    final params = <String, String>{
      if (query != null)
        for (final e in query.entries)
          if (e.value != null && '${e.value}'.isNotEmpty) e.key: '${e.value}',
    };
    return Uri.parse('$baseUrl$path')
        .replace(queryParameters: params.isEmpty ? null : params);
  }

  String? _encode(Object? body) => body == null ? null : jsonEncode(body);

  Map<String, String> _headers(String? token) => {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
      };

  Future<ApiResponse> _send(
    bool auth,
    Future<http.Response> Function(Map<String, String> headers) request, {
    bool notifyOnExpired = true,
  }) async {
    try {
      var token = auth ? session.token : null;
      var res = await request(_headers(token)).timeout(timeout);

      if (res.statusCode == 401 && auth && token != null && !_isPinError(res)) {
        if (await _refresh()) {
          token = session.token;
          res = await request(_headers(token)).timeout(timeout);
        } else if (session.token == null && notifyOnExpired) {
          onSessionExpired?.call();
        }
      }
      return _parse(res);
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw ApiException.timeout();
    } on SocketException {
      throw ApiException.noConnection();
    } on http.ClientException {
      throw ApiException.noConnection();
    }
  }

  /// Server juga memakai 401 untuk PIN transaksi yang salah ("PIN yang
  /// dimasukkan salah.", "PIN lama salah."). Itu bukan token habis: refresh lalu
  /// mengulang akan mengirim PIN salah dua kali, dan bisa mengeluarkan anggota.
  bool _isPinError(http.Response res) => ApiException.fromBody(
        res.statusCode,
        utf8.decode(res.bodyBytes, allowMalformed: true),
      ).message.contains('PIN');

  ApiResponse _parse(http.Response res) {
    final body = utf8.decode(res.bodyBytes);
    if (kDebugMode) debugPrint('[API] ${res.request?.method} ${res.request?.url} → ${res.statusCode}');
    if (res.statusCode >= 200 && res.statusCode < 300) {
      Object? json;
      try {
        json = body.isEmpty ? null : jsonDecode(body);
      } catch (_) {}
      return ApiResponse.fromJson(res.statusCode, json);
    }
    throw ApiException.fromBody(res.statusCode, body);
  }

  /// Satu refresh pada satu waktu; request 401 paralel menunggu hasil yang sama.
  Future<bool> _refresh() async {
    final pending = _refreshing;
    if (pending != null) return pending;
    final future = _doRefresh();
    _refreshing = future;
    try {
      return await future;
    } finally {
      _refreshing = null;
    }
  }

  Future<bool> _doRefresh() async {
    final refreshToken = session.refreshToken;
    if (refreshToken == null || refreshToken.isEmpty) {
      await session.clear();
      return false;
    }
    try {
      final res = await _http
          .post(
            _uri(ApiConstants.refreshToken),
            headers: _headers(null),
            body: jsonEncode({'refreshToken': refreshToken}),
          )
          .timeout(timeout);
      if (res.statusCode == 200) {
        final json = jsonDecode(utf8.decode(res.bodyBytes));
        final token = json is Map && json['data'] is Map
            ? json['data']['token']
            : null;
        if (token is String && token.isNotEmpty) {
          await session.saveToken(token);
          return true;
        }
      }
      // Refresh token ditolak server → sesi tidak bisa dipulihkan.
      if (res.statusCode >= 400 && res.statusCode < 500) await session.clear();
      return false;
    } catch (_) {
      // Gagal jaringan: jangan hapus sesi, biarkan 401 asli yang dilaporkan.
      return false;
    }
  }

  void dispose() => _http.close();
}
