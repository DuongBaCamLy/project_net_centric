// lib/screens/my_library_screen.dart
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../api/manga_service.dart';
import '../models/manga.dart';
import '../widgets/manga_card.dart';
import 'manga_detail_screen.dart';

class MyLibraryScreen extends StatefulWidget {
  const MyLibraryScreen({super.key});

  @override
  State<MyLibraryScreen> createState() => _MyLibraryScreenState();
}

class _MyLibraryScreenState extends State<MyLibraryScreen> {
  final MangaService _mangaService = MangaService();

  bool _isLoading = true;
  String? _error;
  List<Manga> _library = [];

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
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('jwt_token');

      final mangas = await _mangaService.getMyLibrary(token: token);

      if (!mounted) return;
      setState(() {
        _library = mangas;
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

  void _openManga(Manga manga) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MangaDetailScreen(manga: manga),
      ),
    );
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
              : _library.isEmpty
                  ? const Center(
                      child: Text(
                        'Your library is empty.\nStart reading some manga!',
                        textAlign: TextAlign.center,
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: _library.length,
                      separatorBuilder: (_, __) =>
                          const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final manga = _library[index];

                        return MangaCard(
                          manga: manga,
                          isFollowed: true,
                          onTap: () => _openManga(manga),
                        );
                      },
                    ),
    );
  }
}
