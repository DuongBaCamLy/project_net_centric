import 'api_client.dart';
import '../models/manga.dart';

class MangaService {
  final ApiClient _client = ApiClient();

  Future<List<Manga>> getMangaList({String? token}) async {
    final data = await _client.get('/manga', token: token);

    if (data is List) {
      return data.map((e) => Manga.fromJson(e as Map<String, dynamic>)).toList();
    } else if (data is Map && data['manga'] is List) {
      // phòng trường hợp API trả {"manga":[...]}
      final list = data['manga'] as List;
      return list.map((e) => Manga.fromJson(e as Map<String, dynamic>)).toList();
    } else {
      throw Exception('Unexpected manga list format: $data');
    }
  }
  Future<Manga> getMangaById(String id, {String? token}) async {
  final data = await _client.get('/manga/$id', token: token);
  return Manga.fromJson(data as Map<String, dynamic>);
}
}
