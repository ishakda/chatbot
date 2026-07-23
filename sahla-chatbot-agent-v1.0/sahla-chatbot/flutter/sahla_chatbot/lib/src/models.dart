import 'dart:convert';

/// Roles used in the chat UI.
enum ChatRole { user, assistant }

/// One chat message (mirrors the `chatbot_messages` table).
class ChatMessage {
  final String id;
  final ChatRole role;
  String content;
  Map<String, dynamic> metadata;
  final DateTime createdAt;

  /// True while the assistant reply is still streaming in.
  bool isStreaming;

  ChatMessage({
    required this.id,
    required this.role,
    required this.content,
    Map<String, dynamic>? metadata,
    DateTime? createdAt,
    this.isStreaming = false,
  })  : metadata = metadata ?? <String, dynamic>{},
        createdAt = createdAt ?? DateTime.now();

  factory ChatMessage.fromRow(Map<String, dynamic> row) {
    final rawMeta = row['metadata'];
    Map<String, dynamic> meta = {};
    if (rawMeta is Map<String, dynamic>) {
      meta = rawMeta;
    } else if (rawMeta is String && rawMeta.isNotEmpty) {
      try {
        meta = jsonDecode(rawMeta) as Map<String, dynamic>;
      } catch (_) {}
    }
    return ChatMessage(
      id: row['id'].toString(),
      role: row['role'] == 'user' ? ChatRole.user : ChatRole.assistant,
      content: (row['content'] ?? '').toString(),
      metadata: meta,
      createdAt:
          DateTime.tryParse(row['created_at']?.toString() ?? '') ?? DateTime.now(),
    );
  }

  List<ProductCardData> get products {
    final list = metadata['products'];
    if (list is! List) return const [];
    return list
        .whereType<Map>()
        .map((m) => ProductCardData.fromJson(Map<String, dynamic>.from(m)))
        .toList();
  }

  OrderCardData? get order {
    final o = metadata['order'];
    if (o is! Map) return null;
    return OrderCardData.fromJson(Map<String, dynamic>.from(o));
  }

  SupportInfo? get support {
    if (metadata['escalated'] != true) return null;
    final s = metadata['support'];
    if (s is! Map) return null;
    return SupportInfo(
      email: (s['email'] ?? '').toString(),
      phone: (s['phone'] ?? '').toString(),
    );
  }
}

/// Product recommendation card data.
class ProductCardData {
  final String id;
  final String title;
  final num? price;
  final String currency;
  final String? imageUrl;
  final String? seller;
  final num? rating;

  const ProductCardData({
    required this.id,
    required this.title,
    this.price,
    this.currency = 'DA',
    this.imageUrl,
    this.seller,
    this.rating,
  });

  factory ProductCardData.fromJson(Map<String, dynamic> json) => ProductCardData(
        id: (json['id'] ?? '').toString(),
        title: (json['title'] ?? '').toString(),
        price: json['price'] is num
            ? json['price'] as num
            : num.tryParse('${json['price']}'),
        currency: (json['currency'] ?? 'DA').toString(),
        imageUrl: json['image_url']?.toString(),
        seller: json['seller']?.toString(),
        rating: json['rating'] is num
            ? json['rating'] as num
            : num.tryParse('${json['rating']}'),
      );
}

/// Order status card data.
class OrderCardData {
  final String id;
  final String status;
  final num? total;
  final String currency;
  final DateTime? createdAt;

  const OrderCardData({
    required this.id,
    required this.status,
    this.total,
    this.currency = 'DA',
    this.createdAt,
  });

  factory OrderCardData.fromJson(Map<String, dynamic> json) => OrderCardData(
        id: (json['id'] ?? '').toString(),
        status: (json['status'] ?? 'unknown').toString(),
        total: json['total'] is num
            ? json['total'] as num
            : num.tryParse('${json['total']}'),
        currency: (json['currency'] ?? 'DA').toString(),
        createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
      );
}

/// Support contact info shown after escalation.
class SupportInfo {
  final String email;
  final String phone;
  const SupportInfo({required this.email, required this.phone});
}

// ------------------------------------------------------------
// SSE events emitted by the Edge Function
// ------------------------------------------------------------
sealed class ChatEvent {
  const ChatEvent();
}

class StatusEvent extends ChatEvent {
  /// Tool being executed: thinking | search_products | get_order_status |
  /// search_faqs | escalate_to_support
  final String tool;
  const StatusEvent(this.tool);
}

class DeltaEvent extends ChatEvent {
  final String text;
  const DeltaEvent(this.text);
}

class DoneEvent extends ChatEvent {
  final String? conversationId;
  final String? messageId;
  final Map<String, dynamic> metadata;
  const DoneEvent({this.conversationId, this.messageId, this.metadata = const {}});
}

class ErrorEvent extends ChatEvent {
  final String message;
  const ErrorEvent(this.message);
}

// ------------------------------------------------------------
// Small helpers
// ------------------------------------------------------------

/// "12500" -> "12 500 DA"
String formatPrice(num? price, {String currency = 'DA'}) {
  if (price == null) return '';
  final isInt = price == price.roundToDouble();
  final fixed = price.toStringAsFixed(isInt ? 0 : 2);
  final parts = fixed.split('.');
  final grouped = parts[0].replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (m) => ' ',
  );
  final numText = parts.length > 1 ? '$grouped.${parts[1]}' : grouped;
  return '$numText $currency';
}

/// Detects Arabic script for per-message RTL rendering.
bool isArabicText(String text) => RegExp(r'[؀-ۿ]').hasMatch(text);
