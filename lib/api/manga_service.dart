import 'api_client.dart';
import '../models/manga.dart';

class MangaService {
  final ApiClient _client = ApiClient();

  Future<List<Manga>> getMangaList({String? token}) async {
    final data = await _client.get('/manga', token: token);

    if (data is List) {
      return data
          .map((e) => Manga.fromJson(e as Map<String, dynamic>))
          .toList();
    } else if (data is Map && data['manga'] is List) {
      // phòng trường hợp API trả {"manga":[...]}
      final list = data['manga'] as List;
      return list
          .map((e) => Manga.fromJson(e as Map<String, dynamic>))
          .toList();
    } else {
      throw Exception('Unexpected manga list format: $data');
    }
  }

  Future<Manga> getMangaById(String id, {String? token}) async {
    final data = await _client.get('/manga/$id', token: token);
    return Manga.fromJson(data as Map<String, dynamic>);
  }

    Future<List<Manga>> getMyLibrary({String? token}) async {
    final data = await _client.get('/library', token: token);

    if (data is Map) {
      final items = data['items'];

      if (items is List) {
        return items
            .map((e) => Manga.fromJson(e as Map<String, dynamic>))
            .toList();
      }

      // Nếu items == null hoặc không phải list -> trả list rỗng
      if (items == null) {
        return <Manga>[];
      }
    }

    throw Exception('Unexpected library format: $data');
  }

  Future<void> followManga(String mangaId, {String? token}) async {
    await _client.post(
      '/library/follow',
      {
        'manga_id': mangaId, 
      },
      token: token,
    );
  }
}
