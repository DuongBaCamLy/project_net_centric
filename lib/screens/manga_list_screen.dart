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
  bool _isLoading = true;
  String? _error;

  Future<void> _loadManga() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('jwt_token');

      final list = await _mangaService.getMangaList(token: token);
      setState(() {
        _mangaList = list;
      });
    } catch (e) {
      setState(() {
        _error = 'Failed to load manga list';
      });
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  void initState() {
    super.initState();
    _loadManga();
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
                      return MangaCard(
                        manga: manga,
                        onTap: () => _openDetail(manga),
                      );
                    },
                  ),
      ),
    );
  }
}
