import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'package:socket_io_common/src/util/event_emitter.dart';

class ChatScreen extends StatefulWidget {
  final String serverUrl;
  final String myId;
  final String peerId;
  final String peerName;
  final String? peerAvatarUrl;

  const ChatScreen({
    super.key,
    required this.serverUrl,
    required this.myId,
    required this.peerId,
    required this.peerName,
    this.peerAvatarUrl,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> with WidgetsBindingObserver {
  final _textCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  final _inputFocus = FocusNode();

  late final String chatId; // smallerUID_biggerUID
  IO.Socket? _socket;

  final List<_Message> _messages = [];
  bool _sending = false;
  bool _peerTyping = false;
  Timer? _typingDebounce;

  @override
  void initState() {
    super.initState();
    chatId = _buildChatId(widget.myId, widget.peerId);
    _connectSocket();
  }

  @override
  void dispose() {
    _typingDebounce?.cancel();
    _socket?.offAny((_) {} as AnyEventHandler?);
    _socket?.dispose();
    _textCtrl.dispose();
    _scrollCtrl.dispose();
    _inputFocus.dispose();
    super.dispose();
  }

  String _buildChatId(String a, String b) =>
      (a.compareTo(b) < 0) ? '${a}_$b' : '${b}_$a';

  void _connectSocket() {
    // Basic auth/query can be added if needed
    final socket = IO.io(
      widget.serverUrl,
      IO.OptionBuilder()
          .setTransports(['websocket'])
          .enableReconnection()
          .setQuery({'userId': widget.myId})
          .build(),
    );

    socket.onConnect((_) {
      // join room for this chat
      socket.emit('join', {'room': chatId, 'userId': widget.myId});
    });

    socket.on('message', (data) {
      // expected: { id, text, senderId, ts }
      final map = (data is String) ? jsonDecode(data) : Map<String, dynamic>.from(data);
      _messages.add(_Message.fromMap(map));
      setState(() {});
      _jumpToBottomSoon();
    });

    socket.on('typing', (data) {
      final map = (data is String) ? jsonDecode(data) : Map<String, dynamic>.from(data);
      if (map['room'] == chatId && map['userId'] == widget.peerId) {
        setState(() => _peerTyping = true);
      }
    });

    socket.on('stop_typing', (data) {
      final map = (data is String) ? jsonDecode(data) : Map<String, dynamic>.from(data);
      if (map['room'] == chatId && map['userId'] == widget.peerId) {
        setState(() => _peerTyping = false);
      }
    });

    socket.onDisconnect((_) {});
    socket.onError((e) {});

    _socket = socket;
  }

  Future<void> _send() async {
    final text = _textCtrl.text.trim();
    if (text.isEmpty || _sending || _socket == null) return;
    setState(() => _sending = true);
    try {
      final msg = {
        'room': chatId,
        'text': text,
        'senderId': widget.myId,
        'ts': DateTime.now().millisecondsSinceEpoch,
      };
      _socket!.emit('send_message', msg);
      // Optimistic UI:
      _messages.add(_Message(
        id: 'local_${DateTime.now().microsecondsSinceEpoch}',
        text: text,
        senderId: widget.myId,
        ts: msg['ts'] as int,
      ));
      _textCtrl.clear();
      setState(() {});
      _emitStopTyping();
      _jumpToBottomSoon();
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  void _onTextChanged(String _) {
    _emitTyping();
    _typingDebounce?.cancel();
    _typingDebounce = Timer(const Duration(milliseconds: 900), _emitStopTyping);
  }

  void _emitTyping() {
    _socket?.emit('typing', {'room': chatId, 'userId': widget.myId});
  }

  void _emitStopTyping() {
    _socket?.emit('stop_typing', {'room': chatId, 'userId': widget.myId});
  }

  void _jumpToBottomSoon() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollCtrl.hasClients) return;
      _scrollCtrl.animateTo(
        _scrollCtrl.position.maxScrollExtent + 60,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundImage: (widget.peerAvatarUrl != null && widget.peerAvatarUrl!.isNotEmpty)
                  ? NetworkImage(widget.peerAvatarUrl!)
                  : null,
              child: (widget.peerAvatarUrl == null || widget.peerAvatarUrl!.isEmpty)
                  ? Text(widget.peerName.isNotEmpty ? widget.peerName[0].toUpperCase() : '?')
                  : null,
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.peerName, style: const TextStyle(fontWeight: FontWeight.w600)),
                if (_peerTyping)
                  const Text('typing…', style: TextStyle(fontSize: 12)),
              ],
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView.builder(
                controller: _scrollCtrl,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                itemCount: _messages.length,
                itemBuilder: (context, i) {
                  final m = _messages[i];
                  final isMine = m.senderId == widget.myId;
                  return Align(
                    alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 320),
                      child: Container(
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: isMine
                              ? (isDark ? Colors.blue[700] : Colors.blue[100])
                              : (isDark ? Colors.grey[800] : Colors.white),
                          borderRadius: BorderRadius.only(
                            topLeft: const Radius.circular(14),
                            topRight: const Radius.circular(14),
                            bottomLeft: Radius.circular(isMine ? 14 : 4),
                            bottomRight: Radius.circular(isMine ? 4 : 14),
                          ),
                          border: Border.all(
                            color: isDark ? Colors.white12 : Colors.black12,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment:
                          isMine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                          children: [
                            Text(
                              m.text,
                              style: const TextStyle(fontSize: 15, height: 1.25),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _formatTime(m.ts),
                              style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            _InputBar(
              controller: _textCtrl,
              sending: _sending,
              onChanged: _onTextChanged,
              onSend: _send,
            ),
          ],
        ),
      ),
    );
  }

  String _formatTime(int ts) {
    final dt = DateTime.fromMillisecondsSinceEpoch(ts);
    final hh = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final mm = dt.minute.toString().padLeft(2, '0');
    final ampm = dt.hour >= 12 ? 'PM' : 'AM';
    return '$hh:$mm $ampm';
  }
}

class _InputBar extends StatelessWidget {
  final TextEditingController controller;
  final bool sending;
  final ValueChanged<String> onChanged;
  final VoidCallback onSend;

  const _InputBar({
    required this.controller,
    required this.sending,
    required this.onChanged,
    required this.onSend,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          border: Border(top: BorderSide(color: Colors.grey.withOpacity(0.2))),
        ),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: controller,
                minLines: 1,
                maxLines: 5,
                onChanged: onChanged,
                textInputAction: TextInputAction.newline,
                decoration: const InputDecoration(
                  hintText: 'Message',
                  border: OutlineInputBorder(borderSide: BorderSide.none),
                  isDense: true,
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              onPressed: sending ? null : onSend,
              icon: const Icon(Icons.send),
            )
          ],
        ),
      ),
    );
  }
}

class _Message {
  final String id;
  final String text;
  final String senderId;
  final int ts;

  _Message({
    required this.id,
    required this.text,
    required this.senderId,
    required this.ts,
  });

  factory _Message.fromMap(Map<String, dynamic> m) => _Message(
    id: (m['id'] ?? '').toString(),
    text: (m['text'] ?? '').toString(),
    senderId: (m['senderId'] ?? '').toString(),
    ts: (m['ts'] ?? 0) is int ? m['ts'] as int : int.tryParse(m['ts'].toString()) ?? 0,
  );
}
