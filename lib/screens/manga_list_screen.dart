import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../api/manga_service.dart';
import '../models/manga.dart';
import '../widgets/manga_card.dart';
import 'manga_detail_screen.dart';
import 'my_library_screen.dart';
import 'chat_screen.dart';
import 'notification_screen.dart';

class MangaListScreen extends StatefulWidget {
  const MangaListScreen({super.key});

  @override
  State<MangaListScreen> createState() => _MangaListScreenState();
}

class _MangaListScreenState extends State<MangaListScreen> {
  final MangaService _mangaService = MangaService();

  List<Manga> _mangaList = [];
  Set<String> _followedIds = {};
  bool _isLoading = true;
  String? _error;

  // ✅ CHỈ MỘT HÀM _loadManga – phiên bản đã sửa
  Future<void> _loadManga() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('jwt_token');

      // 1) Luôn cố gắng load danh sách manga trước
      final list = await _mangaService.getMangaList(token: token);

      // 2) Thử load library, nếu lỗi thì bỏ qua – chỉ log, không phá UI
      Set<String> followedIds = {};
      try {
        final myLibrary = await _mangaService.getMyLibrary(token: token);
        followedIds = myLibrary.map((m) => m.id).toSet();
      } catch (e) {
        // Chỉ in log cho biết, không set _error
        // ignore: avoid_print
        print('getMyLibrary failed: $e');
      }

      if (!mounted) return;
      setState(() {
        _mangaList = list;
        _followedIds = followedIds;
      });
      
      print('Loaded manga: ${_mangaList.map((m) => m.id).toList()}');

    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Failed to load manga list\n$e';
      });
    } finally {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  @override
  void initState() {
    super.initState();
    _loadManga();
  }

  // ✅ Hàm _followManga nằm TRONG class
  Future<void> _followManga(Manga manga) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('jwt_token');

      print('FOLLOW ID: ${manga.id}');   
      print('TOKEN: $token');

      await _mangaService.followManga(manga.id, token: token);

      if (!mounted) return;
      setState(() {
        _followedIds.add(manga.id);
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Added "${manga.title}" to your library')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to follow manga')),
      );
    }
  }

  void _openDetail(Manga manga) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MangaDetailScreen(manga: manga),
      ),
    );
  }

  void _openMyLibrary() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const MyLibraryScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('MangaHub Library'),
        backgroundColor: const Color(0xFFD0B3E1),
        elevation: 1,
        actions: [
          // Chat
          IconButton(
            icon: const Icon(Icons.chat_bubble_outline),
            tooltip: 'Chat',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const ChatScreen(),
                ),
              );
            },
          ),

          // My Library
          IconButton(
            icon: const Icon(Icons.library_books),
            tooltip: 'My Library',
            onPressed: _openMyLibrary,
          ),

          // Notifications
          IconButton(
            icon: const Icon(Icons.notifications_none_rounded),
            tooltip: 'Notifications',
            onPressed: () {
              Navigator.pushNamed(context, '/notifications');
            },
          ),
        ],
      ),
      backgroundColor: const Color(0xFFF5ECF7),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? Center(child: Text(_error!))
                : ListView.separated(
                    itemCount: _mangaList.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final manga = _mangaList[index];
                      final isFollowed = _followedIds.contains(manga.id);

                      return MangaCard(
                        manga: manga,
                        isFollowed: isFollowed,
                        onFollow: () => _followManga(manga),
                        onTap: () => _openDetail(manga),
                      );
                    },
                  ),
      ),
    );
  }
}
