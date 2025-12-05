import 'package:flutter/material.dart';

import '../models/manga.dart';
import '../api/user_service.dart';

class MangaDetailScreen extends StatefulWidget {
  static const String routeName = '/manga-detail';

  final Manga manga;

  const MangaDetailScreen({super.key, required this.manga});

  @override
  State<MangaDetailScreen> createState() => _MangaDetailScreenState();
}

class _MangaDetailScreenState extends State<MangaDetailScreen> {
  final UserService _userService = UserService();
  final TextEditingController _chapterController = TextEditingController();

  bool _isUpdating = false;
  String? _errorMessage;
  String? _successMessage;

  @override
  void initState() {
    super.initState();
    // Mặc định gợi ý chương 1
    _chapterController.text = '1';
  }

  Future<void> _handleUpdateProgress() async {
    final text = _chapterController.text.trim();
    final chapter = int.tryParse(text);

    if (chapter == null || chapter <= 0) {
      setState(() {
        _errorMessage = 'Chapter phải là số nguyên dương.';
        _successMessage = null;
      });
      return;
    }

    setState(() {
      _isUpdating = true;
      _errorMessage = null;
      _successMessage = null;
    });

    try {
      await _userService.updateProgress(
        mangaId: widget.manga.id,
        currentChapter: chapter,
      );

      setState(() {
        _successMessage =
            'Đã cập nhật progress: ${widget.manga.title} → chapter $chapter';
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Progress saved: chapter $chapter',
            ),
          ),
        );
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Lỗi cập nhật progress. Hãy kiểm tra API server.';
      });
    } finally {
      if (mounted) {
        setState(() => _isUpdating = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final manga = widget.manga;

    return Scaffold(
      appBar: AppBar(
        title: Text(manga.title),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              manga.title,
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text('Author: ${manga.author}', style: const TextStyle(fontSize: 16)),
            const SizedBox(height: 8),
            Text('Status: ${manga.status}'),
            const SizedBox(height: 8),
            Text('Total chapters: ${manga.totalChapters}'),
            const SizedBox(height: 16),
            const Text(
              'Description',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: SingleChildScrollView(
                child: Text(manga.description),
              ),
            ),
            const Divider(height: 32),
            const Text(
              'Update reading progress',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                SizedBox(
                  width: 120,
                  child: TextField(
                    controller: _chapterController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Chapter',
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                ElevatedButton(
                  onPressed: _isUpdating ? null : _handleUpdateProgress,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                  child: _isUpdating
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Save'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (_errorMessage != null)
              Text(
                _errorMessage!,
                style: const TextStyle(color: Colors.red),
              ),
            if (_successMessage != null)
              Text(
                _successMessage!,
                style: const TextStyle(color: Colors.green),
              ),
          ],
        ),
      ),
    );
  }
}
