import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'config.dart';
import 'models.dart';

/// Talks to the `sahla-agent` Edge Function (SSE) and reads chat
/// history straight from Supabase (protected by Row Level Security).
class SahlaChatService {
  final SahlaChatConfig config;
  final http.Client _client = http.Client();

  SahlaChatService(this.config);

  void dispose() => _client.close();

  // ----------------------------------------------------------
  // History (direct Supabase reads — RLS protected)
  // ----------------------------------------------------------

  /// Recent conversations of the logged-in user.
  Future<List<Map<String, dynamic>>> loadConversations({int limit = 20}) async {
    final rows = await config.supabase
        .from('chatbot_conversations')
        .select('id, title, status, language, updated_at')
        .order('updated_at', ascending: false)
        .limit(limit);
    return List<Map<String, dynamic>>.from(rows);
  }

  /// All messages of one conversation, oldest first.
  Future<List<ChatMessage>> loadMessages(String conversationId) async {
    final rows = await config.supabase
        .from('chatbot_messages')
        .select('id, role, content, metadata, created_at')
        .eq('conversation_id', conversationId)
        .order('created_at', ascending: true);
    return List<Map<String, dynamic>>.from(rows)
        .map(ChatMessage.fromRow)
        .toList();
  }

  // ----------------------------------------------------------
  // Sending a message (SSE stream)
  // ----------------------------------------------------------

  /// Sends [text] to the agent and emits [ChatEvent]s:
  /// [StatusEvent] -> [DeltaEvent]* -> [DoneEvent] (or [ErrorEvent]).
  Stream<ChatEvent> sendMessage({
    required String text,
    String? conversationId,
    String? language,
  }) async* {
    final session = config.supabase.auth.currentSession;
    if (session == null) {
      yield const ErrorEvent('not_logged_in');
      return;
    }

    final request = http.Request('POST', config.agentEndpoint)
      ..headers.addAll({
        'Authorization': 'Bearer ${session.accessToken}',
        'apikey': config.supabaseAnonKey,
        'Content-Type': 'application/json',
        'Accept': 'text/event-stream',
      })
      ..body = jsonEncode({
        'message': text,
        if (conversationId != null) 'conversation_id': conversationId,
        'language': language ?? config.language,
      });

    http.StreamedResponse response;
    try {
      response = await _client.send(request);
    } catch (e) {
      yield ErrorEvent('network: $e');
      return;
    }

    if (response.statusCode != 200) {
      final body = await response.stream.bytesToString();
      yield ErrorEvent('HTTP ${response.statusCode}: $body');
      return;
    }

    // ---- Parse the SSE stream ----
    String? currentEvent;
    final lines = response.stream
        .transform(utf8.decoder)
        .transform(const LineSplitter());

    try {
      await for (final line in lines) {
        if (line.startsWith('event:')) {
          currentEvent = line.substring(6).trim();
        } else if (line.startsWith('data:')) {
          final raw = line.substring(5).trim();
          if (raw.isEmpty) continue;
          Map<String, dynamic> data;
          try {
            data = jsonDecode(raw) as Map<String, dynamic>;
          } catch (_) {
            continue;
          }
          final event = _mapEvent(currentEvent, data);
          if (event != null) yield event;
        } else if (line.isEmpty) {
          currentEvent = null;
        }
      }
    } catch (e) {
      yield ErrorEvent('stream: $e');
    }
  }

  ChatEvent? _mapEvent(String? event, Map<String, dynamic> data) {
    switch (event) {
      case 'status':
        return StatusEvent((data['tool'] ?? 'thinking').toString());
      case 'delta':
        return DeltaEvent((data['text'] ?? '').toString());
      case 'done':
        return DoneEvent(
          conversationId: data['conversation_id']?.toString(),
          messageId: data['message_id']?.toString(),
          metadata: data['metadata'] is Map
              ? Map<String, dynamic>.from(data['metadata'] as Map)
              : const {},
        );
      case 'error':
        return ErrorEvent((data['message'] ?? 'unknown error').toString());
      default:
        return null;
    }
  }
}
