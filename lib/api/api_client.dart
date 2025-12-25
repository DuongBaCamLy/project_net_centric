import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiClient {
  // ✅ Windows Desktop: dùng localhost
  static const String baseUrl = 'http://localhost:8080';

  Future<Map<String, dynamic>> post(
    String path,
    Map<String, dynamic> body, {
    String? token,
  }) async {
    final uri = Uri.parse('$baseUrl$path');

    final headers = <String, String>{
      'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };

    final res = await http.post(uri, headers: headers, body: jsonEncode(body));

    // ✅ debug để bạn nhìn ngay backend trả gì
    print('POST $path -> ${res.statusCode}');
    print('Body: ${res.body}');

    if (res.statusCode >= 200 && res.statusCode < 300) {
      if (res.body.isEmpty) return <String, dynamic>{};
      final decoded = jsonDecode(res.body);
      return decoded is Map<String, dynamic> ? decoded : {'data': decoded};
    }

    throw Exception('POST $path failed: ${res.statusCode} - ${res.body}');
  }

  Future<dynamic> get(String path, {String? token}) async {
    final uri = Uri.parse('$baseUrl$path');

    final headers = <String, String>{
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };

    final res = await http.get(uri, headers: headers);

    print('GET $path -> ${res.statusCode}');
    print('Body: ${res.body}');

    if (res.statusCode >= 200 && res.statusCode < 300) {
      if (res.body.isEmpty) return null;
      return jsonDecode(res.body);
    }

    throw Exception('GET $path failed: ${res.statusCode} - ${res.body}');
  }

  Future<Map<String, dynamic>> put(
    String path,
    Map<String, dynamic> body, {
    String? token,
  }) async {
    final uri = Uri.parse('$baseUrl$path');

    final headers = <String, String>{
      'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };

    final res = await http.put(uri, headers: headers, body: jsonEncode(body));

    print('PUT $path -> ${res.statusCode}');
    print('Body: ${res.body}');

    if (res.statusCode >= 200 && res.statusCode < 300) {
      if (res.body.isEmpty) return <String, dynamic>{};
      final decoded = jsonDecode(res.body);
      return decoded is Map<String, dynamic> ? decoded : {'data': decoded};
    }

    throw Exception('PUT $path failed: ${res.statusCode} - ${res.body}');
  }
}
