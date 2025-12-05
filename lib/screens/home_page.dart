import 'package:flutter/material.dart';
import '../api/api_client.dart';
import 'manga_detail_page.dart';

class HomePage extends StatefulWidget {
  @override
  _HomePageState createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<dynamic> mangaList = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    loadManga();
  }

  void loadManga() async {
    try {
      var data = await ApiClient().getMangaList();
      setState(() {
        mangaList = data;
        loading = false;
      });
    } catch (e) {
      print("Lỗi load manga: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFFF5ECF7),
      appBar: AppBar(
        title: Text("MangaHub"),
        backgroundColor: Color(0xFFD0B3E1),
      ),
      body: loading
          ? Center(child: CircularProgressIndicator())
          : ListView.builder(
              itemCount: mangaList.length,
              itemBuilder: (context, index) {
                final m = mangaList[index];
                return ListTile(
                  title: Text(m["title"]),
                  subtitle: Text("Author: ${m["author"]}"),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            MangaDetailPage(mangaId: m["id"]),
                      ),
                    );
                  },
                );
              },
            ),
    );
  }
}
