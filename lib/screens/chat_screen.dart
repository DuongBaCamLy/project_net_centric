import 'package:flutter/material.dart';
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

class _ChatScreenState extends State<ChatScreen> {
  late WebSocketChannel _channel;
  final List<ChatMessage> _messages = [];
  final TextEditingController _controller = TextEditingController();

  // Lưu lại message mình vừa gửi để nhận diện echo từ server
  String? _pendingMyMessage;

  bool _connected = false;

  @override
  void initState() {
    super.initState();
    _connectWebSocket();
  }

  void _connectWebSocket() {
  _channel = IOWebSocketChannel.connect('ws://localhost:8082/ws');

  // Vừa connect xong thì đánh dấu đã kết nối
  setState(() {
    _connected = true;
  });

  _channel.stream.listen(
    (data) {
      final msg = data.toString();

      setState(() {
        // Nếu server gửi lại đúng message mình vừa gửi → bỏ qua echo
        if (_pendingMyMessage != null && msg == _pendingMyMessage) {
          _pendingMyMessage = null; // reset
        } else {
          // Tin nhắn từ người khác
          _messages.add(ChatMessage(text: msg, isMine: false));
        }
      });
    },
    onDone: () {
      setState(() {
        _connected = false;
      });
    },
    onError: (error) {
      setState(() {
        _connected = false;
      });
    },
  );
}


  void _sendMessage() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    setState(() {
      // Thêm bong bóng của mình ngay lập tức
      _messages.add(ChatMessage(text: text, isMine: true));
    });

    // Ghi nhớ message này để lát nữa nếu server echo lại thì bỏ qua
    _pendingMyMessage = text;

    _channel.sink.add(text);
    _controller.clear();
  }

  @override
  void dispose() {
    _channel.sink.close();
    _controller.dispose();
    super.dispose();
  }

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
        title: const Text(
          'MangaHub Chat',
          style: TextStyle(
            color: Colors.black87,
            fontWeight: FontWeight.w600,
          ),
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
          // status bar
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
                  Text(
                    _connected
                        ? 'Connected to chat server'
                        : 'Disconnected from server',
                    style: const TextStyle(fontSize: 14),
                  ),
                ],
              ),
            ),
          ),

          // list message
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final msg = _messages[index];
                final align = msg.isMine
                    ? Alignment.centerRight
                    : Alignment.centerLeft;
                final color = msg.isMine
                    ? const Color(0xFFD18CE0)
                    : const Color(0xFFE5E5E5);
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

          // input box
          SafeArea(
            child: Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      decoration: InputDecoration(
                        hintText: 'Enter message...',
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
