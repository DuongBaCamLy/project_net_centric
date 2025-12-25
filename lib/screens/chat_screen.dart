import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:web_socket_channel/io.dart';

class ChatMessage {
  final String text;
  final bool isMine;
  ChatMessage({required this.text, required this.isMine});
}

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> with SingleTickerProviderStateMixin {
  late WebSocketChannel _channel;
  late TabController _tabController;

  final List<ChatMessage> _serverRoom = [];
  final List<ChatMessage> _directRoom = [];

  final TextEditingController _controller = TextEditingController();
  bool _connected = false;

  String _username = ""; // username đã login (VD: "Bao123" hoặc "Ly" hoặc "Bảo")
  String _peer = "";     // người chat direct

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _boot();
  }

  Future<void> _boot() async {
    final prefs = await SharedPreferences.getInstance();
    final u = prefs.getString('username') ?? "";

    setState(() {
      // fallback nếu prefs chưa có (nhưng bạn đã lưu rồi nên thường không cần)
      _username = u.isNotEmpty ? u : "Bao123";

      // ✅ FIX mismatch: Ly phải chat tới đúng username đang online của Bảo
      // Nếu bạn dùng account "Bao123" thì peer của Ly phải là "Bao123"
      if (_username == "Ly") {
        _peer = "Bao123";
      } else if (_username == "Bao123" || _username == "Bảo") {
        _peer = "Ly";
      } else {
        // fallback demo
        _peer = "Ly";
      }
    });

    _connectWebSocket();
  }

  void _connectWebSocket() {
    _channel = IOWebSocketChannel.connect('ws://localhost:8082/ws');

    setState(() => _connected = true);

    // ✅ identify để server map username -> connection
    _channel.sink.add(jsonEncode({
      "type": "identify",
      "username": _username,
    }));

    _channel.stream.listen(
      (data) {
        final raw = data.toString();

        try {
          final decoded = jsonDecode(raw);

          // ===== SERVER ROOM: server_reply =====
          if (decoded is Map && decoded['type'] == 'server_reply') {
            final content = (decoded['content'] ?? '').toString();
            if (content.isNotEmpty) {
              setState(() {
                _serverRoom.add(ChatMessage(text: "SERVER: $content", isMine: false));
              });
            }
            return;
          }

          // ===== DIRECT ROOM: direct =====
          if (decoded is Map && decoded['type'] == 'direct') {
            final from = (decoded['from'] ?? '').toString();
            final content = (decoded['content'] ?? '').toString();
            if (from.isNotEmpty && content.isNotEmpty) {
              setState(() {
                _directRoom.add(ChatMessage(text: "$from: $content", isMine: false));
              });
            }
            return;
          }

          // ===== SYSTEM message =====
          if (decoded is Map && decoded['type'] == 'system') {
            final content = (decoded['content'] ?? '').toString();
            if (content.isNotEmpty) {
              setState(() {
                _directRoom.add(ChatMessage(text: "SYSTEM: $content", isMine: false));
              });
            }
            return;
          }

          // ===== optional: ack =====
          if (decoded is Map && decoded['type'] == 'ack') {
            // bạn có thể bỏ qua ack để UI sạch hơn
            return;
          }
        } catch (_) {
          // ignore non-json
        }
      },
      onDone: () => setState(() => _connected = false),
      onError: (_) => setState(() => _connected = false),
    );
  }

  void _sendMessage() {
    final text = _controller.text.trim();
    if (text.isEmpty || !_connected) return;

    final isServerRoom = _tabController.index == 0;

    if (isServerRoom) {
      // ===== SERVER ROOM =====
      setState(() {
        _serverRoom.add(ChatMessage(text: text, isMine: true));
      });

      _channel.sink.add(jsonEncode({
        "type": "server",
        "from": _username,
        "content": text,
      }));
    } else {
      // ===== DIRECT ROOM =====
      setState(() {
        _directRoom.add(ChatMessage(text: text, isMine: true));
      });

      _channel.sink.add(jsonEncode({
        "type": "direct",
        "from": _username,
        "to": _peer,
        "content": text,
      }));
    }

    _controller.clear();
  }

  @override
  void dispose() {
    _channel.sink.close();
    _controller.dispose();
    _tabController.dispose();
    super.dispose();
  }

  List<ChatMessage> get _currentMessages =>
      _tabController.index == 0 ? _serverRoom : _directRoom;

  String get _roomTitle =>
      _tabController.index == 0 ? "Chat with SERVER" : "Direct chat with $_peer";

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFFF1E4FF),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'MangaHub Chat ($_username)',
          style: const TextStyle(color: Colors.black87, fontWeight: FontWeight.w600),
        ),
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.black87,
          indicatorColor: Colors.black87,
          tabs: const [
            Tab(text: "SERVER ROOM"),
            Tab(text: "DIRECT ROOM"),
          ],
          onTap: (_) => setState(() {}),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: Icon(
              Icons.circle,
              size: 14,
              color: _connected ? Colors.green : Colors.red,
            ),
          )
        ],
      ),
      backgroundColor: const Color(0xFFF9EEFF),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(
                    _connected ? Icons.check_circle : Icons.error,
                    color: _connected ? Colors.green : Colors.red,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _connected ? "Connected • $_roomTitle" : "Disconnected",
                      style: const TextStyle(fontSize: 14),
                    ),
                  ),
                ],
              ),
            ),
          ),

          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              itemCount: _currentMessages.length,
              itemBuilder: (context, index) {
                final msg = _currentMessages[index];
                final align =
                    msg.isMine ? Alignment.centerRight : Alignment.centerLeft;
                final color =
                    msg.isMine ? const Color(0xFFD18CE0) : const Color(0xFFE5E5E5);
                final textColor =
                    msg.isMine ? Colors.white : Colors.black87;

                return Align(
                  alignment: align,
                  child: Container(
                    margin: const EdgeInsets.symmetric(vertical: 6),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Text(
                      msg.text,
                      style: TextStyle(color: textColor, fontSize: 15),
                    ),
                  ),
                );
              },
            ),
          ),

          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      decoration: InputDecoration(
                        hintText: _tabController.index == 0
                            ? 'Message to server...'
                            : 'Message to $_peer...',
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 12),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      onSubmitted: (_) => _sendMessage(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: _connected ? _sendMessage : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFD18CE0),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 12),
                    ),
                    child: const Text(
                      'Send',
                      style: TextStyle(color: Colors.white),
                    ),
                  )
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
