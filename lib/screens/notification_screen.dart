import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({Key? key}) : super(key: key);

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  RawDatagramSocket? _socket;
  final List<String> _notifications = [];

  @override
  void initState() {
    super.initState();
    _startUDPListener();
  }

  @override
  void dispose() {
    _socket?.close();
    super.dispose();
  }

  void _startUDPListener() async {
    _socket = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 7070);
    _socket!.listen((event) {
      if (event == RawSocketEvent.read) {
        final dg = _socket!.receive();
        if (dg != null) {
          final msg = String.fromCharCodes(dg.data).trim();

          setState(() {
            _notifications.add(msg);
          });
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("MangaHub Notifications"),
        backgroundColor: Colors.purple.shade200,
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            alignment: Alignment.centerLeft,
            child: Row(
              children: const [
                Icon(Icons.notifications_active, color: Colors.green),
                SizedBox(width: 8),
                Text("Listening for UDP Notifications...",
                    style: TextStyle(fontSize: 16)),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: _notifications.length,
              itemBuilder: (context, index) {
                return Container(
                  margin: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 6),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    _notifications[index],
                    style: const TextStyle(fontSize: 16),
                  ),
                );
              },
            ),
          ),
        ],
      ),
      backgroundColor: Colors.purple.shade50,
    );
  }
}
