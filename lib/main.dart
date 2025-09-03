import 'dart:convert';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:web_socket_channel/io.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

void main() => runApp(const ChatApp());

const roomId = '627b9de0-417e-4990-b4b3-7b1186cb85e2'; // use same as HTML page
const senderName = 'mobile'; // label for this client

class ChatApp extends StatelessWidget {
  const ChatApp({super.key});
  @override
  Widget build(BuildContext context) => const MaterialApp(
    debugShowCheckedModeBanner: false,
    home: ChatPage(),
  );
}

class ChatPage extends StatefulWidget {
  const ChatPage({super.key});
  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  WebSocketChannel? _channel;
  StreamSubscription? _sub;
  final _controller = TextEditingController();
  final _messages = <String>[];

  void _connect() {
    _disconnect(); // ensure single connection

    // iOS Simulator -> same Mac server can use 127.0.0.1
    // Android Emulator -> use 10.0.2.2 instead of 127.0.0.1
    const url = "ws://127.0.0.1:8000/ws/chat/$roomId/";
    _channel = IOWebSocketChannel.connect(url);

    _sub = _channel!.stream.listen((event) {
      setState(() {
        try {
          final decoded = jsonDecode(event);
          final msg = decoded['message'];
          final sender = decoded['sender'] ?? 'server';
          _messages.add("← [$sender] $msg");
        } catch (_) {
          _messages.add("← $event");
        }
      });
    }, onError: (e) {
      setState(() => _messages.add("❌ $e"));
    }, onDone: () {
      setState(() => _messages.add("⚠️ disconnected"));
    });

    setState(() => _messages.add("✅ connected"));
  }

  void _disconnect() {
    _sub?.cancel();
    _channel?.sink.close();
    _sub = null;
    _channel = null;
  }

  void _send() {
    final text = _controller.text.trim();
    if (text.isEmpty || _channel == null) return;
    final payload = jsonEncode({"type":"chat","message":text,"sender":senderName});
    _channel!.sink.add(payload);
    setState(() => _messages.add("→ [$senderName] $text"));
    _controller.clear();
  }

  @override
  void initState() {
    super.initState();
    _connect();
  }

  @override
  void dispose() {
    _disconnect();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Room Chat (Flutter ↔ Web)")),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: _messages.length,
              itemBuilder: (_, i) => Text(_messages[i], style: const TextStyle(fontSize: 16)),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _controller,
                  decoration: const InputDecoration(
                    hintText: "Type a message…",
                    contentPadding: EdgeInsets.all(12),
                  ),
                  onSubmitted: (_) => _send(),
                ),
              ),
              IconButton(icon: const Icon(Icons.send), onPressed: _send),
            ],
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
