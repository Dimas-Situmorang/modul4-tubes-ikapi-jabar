import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/app_models.dart';
import 'local_store.dart';

class ApiFailure implements Exception {
  final int? statusCode;
  final String message;

  const ApiFailure(this.message, {this.statusCode});

  @override
  String toString() => message;
}

class AuthResult {
  final String token;
  final AppUser user;

  const AuthResult(this.token, this.user);
}

class ApiService {
  final Future<void> Function()? onUnauthorized;
  final http.Client _client = http.Client();

  ApiService({this.onUnauthorized});

  Uri _url(String path) {
    final base = ApiConfig.baseUrl.replaceAll(RegExp(r'/+$'), '');
    return Uri.parse(base + (path.startsWith('/') ? path : '/$path'));
  }

  Future<Map<String, String>> _headers({bool auth = true}) async {
    final headers = <String, String>{
      'Accept': 'application/json',
      'Content-Type': 'application/json',
    };
    if (auth) {
      final session = await LocalStore.readSession();
      final token = session?['token']?.toString();
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
    }
    return headers;
  }

  dynamic _readBody(String body) {
    if (body.isEmpty) return null;
    try {
      return jsonDecode(body);
    } catch (_) {
      return body;
    }
  }

  String _errorMessage(dynamic data, int status) {
    if (data is Map) {
      final message = data['message']?.toString();
      if (message != null && message.isNotEmpty) return message;
      final errors = data['errors'];
      if (errors is Map) {
        final values = errors.values
            .expand((value) => value is List ? value : [value])
            .map((value) => value.toString())
            .toList();
        if (values.isNotEmpty) return values.join('\n');
      }
    }
    if (status == 401) return 'Email atau kata sandi tidak sesuai.';
    if (status == 403) return 'Akses ditolak untuk akun ini.';
    if (status == 409) return 'Data sudah terdaftar.';
    if (status == 422) return 'Periksa kembali data yang diisi.';
    return 'Server mengembalikan kode $status.';
  }

  Future<dynamic> _send(
    String method,
    String path, {
    Map<String, dynamic>? body,
    bool auth = true,
  }) async {
    try {
      final request = http.Request(method, _url(path));
      request.headers.addAll(await _headers(auth: auth));
      if (body != null) request.body = jsonEncode(body);
      final streamed =
          await _client.send(request).timeout(const Duration(seconds: 12));
      final response = await http.Response.fromStream(streamed)
          .timeout(const Duration(seconds: 12));
      final data = _readBody(response.body);
      if (response.statusCode >= 400) {
        if (auth && response.statusCode == 401) {
          await onUnauthorized?.call();
        }
        throw ApiFailure(
          _errorMessage(data, response.statusCode),
          statusCode: response.statusCode,
        );
      }
      return data;
    } on TimeoutException {
      throw const ApiFailure('Koneksi ke server melewati batas waktu.');
    } on ApiFailure {
      rethrow;
    } catch (_) {
      throw const ApiFailure('Server tidak dapat dihubungi.');
    }
  }

  Map<String, dynamic> _map(dynamic value) {
    if (value is Map) return Map<String, dynamic>.from(value);
    return {};
  }

  dynamic _payload(dynamic value) {
    final root = _map(value);
    return root.containsKey('data') ? root['data'] : value;
  }

  List<dynamic> _list(dynamic value) {
    if (value is List) return value;
    final payload = _payload(value);
    if (payload is List) return payload;
    if (payload is Map && payload['data'] is List) {
      return payload['data'] as List;
    }
    return [];
  }

  Future<AuthResult> login(String email, String password) async {
    final result = _map(await _send(
      'POST',
      '/login',
      auth: false,
      body: {'email': email, 'password': password},
    ));
    final data = result['data'] is Map ? _map(result['data']) : result;
    final userData =
        data['user'] is Map ? _map(data['user']) : _map(result['user']);
    final token = data['token']?.toString() ??
        data['access_token']?.toString() ??
        result['token']?.toString();
    if (token == null || userData.isEmpty) {
      throw const ApiFailure('Respons login dari server belum lengkap.');
    }
    return AuthResult(token, AppUser.fromJson(userData));
  }

  Future<void> register({
    required String name,
    required String email,
    required String password,
  }) async {
    await _send(
      'POST',
      '/register',
      auth: false,
      body: {
        'name': name,
        'email': email,
        'password': password,
        'password_confirmation': password,
      },
    );
  }

  Future<void> logout() async {
    await _send('POST', '/logout');
  }

  Future<List<Sensor>> getSensors({String search = ''}) async {
    final suffix =
        search.isEmpty ? '' : '?search=' + Uri.encodeQueryComponent(search);
    final data = await _send('GET', '/sensor$suffix');
    return _list(data).map((item) => Sensor.fromJson(_map(item))).toList();
  }

  Future<Sensor> getSensor(int id) async {
    final data = _map(_payload(await _send('GET', '/sensor/$id')));
    return Sensor.fromJson(data);
  }

  Future<void> addSensor(Map<String, dynamic> values) async {
    await _send('POST', '/sensor', body: values);
  }

  Future<void> updateSensor(int id, Map<String, dynamic> values) async {
    await _send('PATCH', '/sensor/$id', body: values);
  }

  Future<void> deleteSensor(int id) async {
    await _send('DELETE', '/sensor/$id');
  }

  Future<List<FieldReport>> getReports() async {
    final data = await _send('GET', '/laporan');
    return _list(data)
        .map((item) => FieldReport.fromJson(_map(item)))
        .toList();
  }

  Future<void> sendReport({
    required int sensorId,
    required String description,
    Uint8List? fileBytes,
    String? fileName,
    int? reportId,
  }) async {
    final path = reportId == null ? '/laporan' : '/laporan/$reportId';
    final request = http.MultipartRequest('POST', _url(path));
    request.headers.addAll(await _headers());
    request.fields['sensor_id'] = sensorId.toString();
    request.fields['deskripsi_laporan'] = description;
    if (reportId != null) request.fields['_method'] = 'PATCH';
    if (fileBytes != null && fileName != null) {
      request.files.add(
        http.MultipartFile.fromBytes(
          'file_bukti',
          fileBytes,
          filename: fileName,
        ),
      );
    }

    try {
      final streamed =
          await _client.send(request).timeout(const Duration(seconds: 20));
      final response = await http.Response.fromStream(streamed);
      final data = _readBody(response.body);
      if (response.statusCode >= 400) {
        if (response.statusCode == 401) {
          await onUnauthorized?.call();
        }
        throw ApiFailure(
          _errorMessage(data, response.statusCode),
          statusCode: response.statusCode,
        );
      }
    } on TimeoutException {
      throw const ApiFailure('Koneksi ke server melewati batas waktu.');
    } on ApiFailure {
      rethrow;
    } catch (_) {
      throw const ApiFailure('Laporan gagal dikirim ke server.');
    }
  }

  Future<void> deleteReport(int id) async {
    await _send('DELETE', '/laporan/$id');
  }
}
