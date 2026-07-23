import 'dart:async';

import 'package:flutter/material.dart';

import '../chat_service.dart';
import '../config.dart';
import '../l10n.dart';
import '../models.dart';
import 'message_bubble.dart';
import 'widgets.dart';

/// Full chatbot screen — drop it into any Navigator route.
///
/// ```dart
/// Navigator.push(context, MaterialPageRoute(
///   builder: (_) => SahlaChatScreen(config: myChatConfig),
/// ));
/// ```
class SahlaChatScreen extends StatefulWidget {
  final SahlaChatConfig config;

  const SahlaChatScreen({super.key, required this.config});

  @override
  State<SahlaChatScreen> createState() => _SahlaChatScreenState();
}

class _SahlaChatScreenState extends State<SahlaChatScreen> {
  late final SahlaChatService _service;
  late final ChatL10n _l10n;

  final List<ChatMessage> _messages = [];
  final TextEditingController _inputController = TextEditingController();

  String? _conversationId;
  bool _sending = false;
  bool _loadingHistory = false;
  String? _statusText;
  StreamSubscription<ChatEvent>? _subscription;
  int _localId = 0;

  @override
  void initState() {
    super.initState();
    _service = SahlaChatService(widget.config);
    _l10n = ChatL10n(widget.config.language);
    _conversationId = widget.config.conversationId;
    if (_conversationId != null) {
      _loadHistory(_conversationId!);
    } else {
      _addWelcome();
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _service.dispose();
    _inputController.dispose();
    super.dispose();
  }

  void _addWelcome() {
    _messages.add(ChatMessage(
      id: 'welcome',
      role: ChatRole.assistant,
      content: _l10n.welcome,
    ));
  }

  Future<void> _loadHistory(String conversationId) async {
    setState(() => _loadingHistory = true);
    try {
      final history = await _service.loadMessages(conversationId);
      setState(() {
        _messages.clear();
        if (history.isEmpty) _addWelcome();
        _messages.addAll(history);
      });
    } catch (_) {
      setState(_addWelcome);
    } finally {
      if (mounted) setState(() => _loadingHistory = false);
    }
  }

  void _send(String rawText) {
    final text = rawText.trim();
    if (text.isEmpty || _sending) return;

    _inputController.clear();

    final assistantMessage = ChatMessage(
      id: 'local_${_localId++}',
      role: ChatRole.assistant,
      content: '',
      isStreaming: true,
    );

    setState(() {
      _messages.add(ChatMessage(
        id: 'local_${_localId++}',
        role: ChatRole.user,
        content: text,
      ));
      _messages.add(assistantMessage);
      _sending = true;
      _statusText = _l10n.statusFor('thinking');
    });

    _subscription = _service
        .sendMessage(
          text: text,
          conversationId: _conversationId,
          language: widget.config.language,
        )
        .listen(
          (event) => _onEvent(event, assistantMessage),
          onError: (_) => _onEvent(ErrorEvent(_l10n.errorGeneric), assistantMessage),
          onDone: () {
            if (mounted && _sending) {
              setState(() {
                _sending = false;
                _statusText = null;
                assistantMessage.isStreaming = false;
                if (assistantMessage.content.isEmpty) {
                  assistantMessage.content = _l10n.errorGeneric;
                }
              });
            }
          },
        );
  }

  void _onEvent(ChatEvent event, ChatMessage assistantMessage) {
    if (!mounted) return;
    setState(() {
      switch (event) {
        case StatusEvent(:final tool):
          _statusText = _l10n.statusFor(tool);
        case DeltaEvent(:final text):
          _statusText = null;
          assistantMessage.content += text;
        case DoneEvent(:final conversationId, :final metadata):
          _conversationId = conversationId ?? _conversationId;
          assistantMessage.metadata = metadata;
          assistantMessage.isStreaming = false;
          _sending = false;
          _statusText = null;
        case ErrorEvent(:final message):
          assistantMessage.isStreaming = false;
          assistantMessage.content = message == 'not_logged_in'
              ? _l10n.notLoggedIn
              : _l10n.errorGeneric;
          _sending = false;
          _statusText = null;
      }
    });
  }

  bool get _showStarters =>
      !_sending && _messages.length <= 1 && _conversationId == null;

  @override
  Widget build(BuildContext context) {
    final config = widget.config;

    return Directionality(
      textDirection: _l10n.direction,
      child: Scaffold(
        backgroundColor: const Color(0xFFF5F6F8),
        appBar: AppBar(
          backgroundColor: config.primaryColor,
          foregroundColor: Colors.white,
          elevation: 0,
          titleSpacing: 0,
          title: Row(
            children: [
              CircleAvatar(
                backgroundColor: Colors.white.withOpacity(0.2),
                child: const Icon(Icons.storefront, color: Colors.white, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      config.botName ?? _l10n.botName,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                      overflow: TextOverflow.ellipsis,
                    ),
                    Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: Color(0xFF6EF17E),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          _l10n.online,
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.white.withOpacity(0.85),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        body: Column(
          children: [
            Expanded(
              child: _loadingHistory
                  ? const Center(child: CircularProgressIndicator())
                  : ListView.builder(
                      reverse: true,
                      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
                      itemCount: _messages.length,
                      itemBuilder: (context, index) {
                        final message = _messages[_messages.length - 1 - index];
                        return MessageBubble(
                          message: message,
                          config: config,
                          l10n: _l10n,
                        );
                      },
                    ),
            ),
            if (_showStarters)
              QuickReplies(
                options: _l10n.starters,
                color: config.primaryColor,
                onTap: _send,
              ),
            if (_statusText != null)
              StatusRow(text: _statusText!, color: config.primaryColor),
            ChatInputBar(
              controller: _inputController,
              hint: _l10n.inputHint,
              enabled: !_sending,
              accentColor: config.accentColor,
              onSend: _send,
            ),
          ],
        ),
      ),
    );
  }
}
