// lib/screens/my_library_screen.dart
import 'package:flutter/material.dart';

import '../api/user_service.dart';
import '../models/library_item.dart';
import '../widgets/manga_card.dart';
import '../api/manga_service.dart';
import '../models/manga.dart';
import 'manga_detail_screen.dart';

class MyLibraryScreen extends StatefulWidget {
  const MyLibraryScreen({super.key});

  @override
  State<MyLibraryScreen> createState() => _MyLibraryScreenState();
}

class _MyLibraryScreenState extends State<MyLibraryScreen> {
  final UserService _userService = UserService();
  final MangaService _mangaService = MangaService();

  bool _isLoading = true;
  String? _error;
  List<LibraryItem> _items = [];

  @override
  void initState() {
    super.initState();
    _loadLibrary();
  }

  Future<void> _loadLibrary() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final items = await _userService.getMyLibrary();
      if (!mounted) return;
      setState(() {
        _items = items;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Failed to load library';
      });
    } finally {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  Future<void> _openManga(LibraryItem item) async {
    // optional: load manga detail rồi đẩy sang MangaDetailScreen
    try {
      setState(() => _isLoading = true);
      final manga = await _mangaService.getMangaById(item.mangaId);
      if (!mounted) return;
      setState(() => _isLoading = false);

      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => MangaDetailScreen(manga: manga),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to open manga detail')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5ECF7),
      appBar: AppBar(
        backgroundColor: const Color(0xFFD0B3E1),
        title: const Text(
          'My Library',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Reload',
            onPressed: _loadLibrary,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Text(_error!))
              : _items.isEmpty
                  ? const Center(
                      child: Text(
                        'Your library is empty.\nStart reading some manga!',
                        textAlign: TextAlign.center,
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: _items.length,
                      separatorBuilder: (_, __) =>
                          const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final item = _items[index];

                        // Dùng MangaCard cho đẹp – convert tạm thành Manga
                        final fakeManga = Manga(
                          id: item.mangaId,
                          title: item.title,
                          author: item.author,
                          status: '',
                          totalChapters: item.totalChapters ?? 0,
                          description: 'No description available',
                        );

                        final progressText = item.totalChapters != null
                            ? 'Chapter ${item.currentChapter} / ${item.totalChapters}'
                            : 'Chapter ${item.currentChapter}';

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            MangaCard(
                              manga: fakeManga,
                              onTap: () => _openManga(item),
                            ),
                            const SizedBox(height: 4),
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 8.0),
                              child: Text(
                                progressText,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: Colors.grey,
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
    );
  }
}
