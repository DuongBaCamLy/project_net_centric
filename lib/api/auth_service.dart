import 'package:shared_preferences/shared_preferences.dart';
import 'api_client.dart';

class AuthService {
  final ApiClient _client = ApiClient();

  /// Login và lưu token + username
  Future<String> login(String username, String password) async {
    final data = await _client.post('/auth/login', {
      'username': username,
      'password': password,
    });

    // Go backend trả: {"message":"login success","token":"..."}
    final token = data['token'] as String? ?? '';
    if (token.isEmpty) {
      throw Exception('Token empty');
    }

    final prefs = await SharedPreferences.getInstance();

    // ✅ LƯU TOKEN
    await prefs.setString('jwt_token', token);

    // ✅ LƯU USERNAME (CỰC KỲ QUAN TRỌNG CHO CHAT)
    await prefs.setString('username', username);

    return token;
  }

  /// Lấy token đã lưu
  Future<String?> getSavedToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('jwt_token');
  }

  /// Lấy username đã lưu (dùng cho ChatScreen)
  Future<String?> getSavedUsername() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('username');
  }

  /// Logout
  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('jwt_token');
    await prefs.remove('username');
  }
}
