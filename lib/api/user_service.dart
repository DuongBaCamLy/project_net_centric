// lib/api/user_service.dart
import 'package:shared_preferences/shared_preferences.dart';

import 'api_client.dart';
import '../models/library_item.dart';

class UserService {
  final ApiClient _client = ApiClient();

  /// Cập nhật progress đọc manga cho user hiện tại
  Future<void> updateProgress({
    required String mangaId,
    required int currentChapter,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('jwt_token');

    if (token == null || token.isEmpty) {
      throw Exception('User not logged in');
    }

    await _client.put(
      '/users/progress',
      {
        'manga_id': mangaId,
        'current_chapter': currentChapter,
      },
      token: token,
    );
  }

  /// Lấy danh sách manga trong thư viện của user
  Future<List<LibraryItem>> getMyLibrary() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('jwt_token');

    if (token == null || token.isEmpty) {
      throw Exception('User not logged in');
    }

    final data = await _client.get(
      '/users/library',
      token: token,
    );

    // Nếu backend trả dạng { "items": [...] }
    if (data is Map<String, dynamic> && data['items'] is List) {
      final list = data['items'] as List;
      return list
          .map((e) => LibraryItem.fromJson(e as Map<String, dynamic>))
          .toList();
    }

    // Nếu backend trả thẳng là một List
    if (data is List) {
      return data
          .map((e) => LibraryItem.fromJson(e as Map<String, dynamic>))
          .toList();
    }

    // Trường hợp khác → trả list rỗng, tránh app crash
    return <LibraryItem>[];
  }
}
