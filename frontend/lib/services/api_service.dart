import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiException implements Exception {
  final String message;
  final int? statusCode;

  ApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

class ApiService {
  static const bool useMock = false;
  static const String baseUrl = 'http://127.0.0.1:5000/api';

  String? _token;

  void setToken(String? token) {
    _token = token;
  }

  String? get token => _token;

  Map<String, String> _headers() {
    final headers = <String, String>{
      'Content-Type': 'application/json',
    };
    if (_token != null && _token!.isNotEmpty) {
      headers['Authorization'] = 'Bearer $_token';
    }
    return headers;
  }

  String _extractErrorMessage(http.Response response, String fallback) {
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        if (decoded['erro'] != null) return decoded['erro'].toString();
        if (decoded['error'] != null) return decoded['error'].toString();
        if (decoded['mensagem'] != null) return decoded['mensagem'].toString();
      }
    } catch (_) {}
    return fallback;
  }

  Future<dynamic> get(String endpoint) async {
    final cleanEndpoint =
        endpoint.startsWith('/') ? endpoint : '/$endpoint';
    final response = await http.get(
      Uri.parse('$baseUrl$cleanEndpoint'),
      headers: _headers(),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (response.body.isEmpty) return null;
      return jsonDecode(response.body);
    }

    throw ApiException(
      _extractErrorMessage(response, 'Erro na requisição GET $cleanEndpoint.'),
      statusCode: response.statusCode,
    );
  }

  Future<dynamic> post(String endpoint, [dynamic body]) async {
    final cleanEndpoint =
        endpoint.startsWith('/') ? endpoint : '/$endpoint';
    final response = await http.post(
      Uri.parse('$baseUrl$cleanEndpoint'),
      headers: _headers(),
      body: jsonEncode(body ?? {}),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (response.body.isEmpty) return null;
      return jsonDecode(response.body);
    }

    throw ApiException(
      _extractErrorMessage(response, 'Erro na requisição POST $cleanEndpoint.'),
      statusCode: response.statusCode,
    );
  }

  Future<dynamic> put(String endpoint, [dynamic body]) async {
    final cleanEndpoint =
        endpoint.startsWith('/') ? endpoint : '/$endpoint';
    final response = await http.put(
      Uri.parse('$baseUrl$cleanEndpoint'),
      headers: _headers(),
      body: jsonEncode(body ?? {}),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (response.body.isEmpty) return null;
      return jsonDecode(response.body);
    }

    throw ApiException(
      _extractErrorMessage(response, 'Erro na requisição PUT $cleanEndpoint.'),
      statusCode: response.statusCode,
    );
  }

  Future<dynamic> delete(String endpoint) async {
    final cleanEndpoint =
        endpoint.startsWith('/') ? endpoint : '/$endpoint';
    final response = await http.delete(
      Uri.parse('$baseUrl$cleanEndpoint'),
      headers: _headers(),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (response.body.isEmpty) return null;
      return jsonDecode(response.body);
    }

    throw ApiException(
      _extractErrorMessage(
        response,
        'Erro na requisição DELETE $cleanEndpoint.',
      ),
      statusCode: response.statusCode,
    );
  }
}