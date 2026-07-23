import 'package:flutter/material.dart';

import '../config.dart';
import '../l10n.dart';
import '../models.dart';
import 'product_card.dart';
import 'widgets.dart';

/// One chat message: bubble + optional rich cards
/// (products / order / support) coming from message metadata.
class MessageBubble extends StatelessWidget {
  final ChatMessage message;
  final SahlaChatConfig config;
  final ChatL10n l10n;

  const MessageBubble({
    super.key,
    required this.message,
    required this.config,
    required this.l10n,
  });

  @override
  Widget build(BuildContext context) {
    final isUser = message.role == ChatRole.user;
    final products = message.products;
    final order = message.order;
    final support = message.support;

    // Per-message direction: Arabic text renders RTL even in a FR UI.
    final contentDirection = isArabicText(message.content)
        ? TextDirection.rtl
        : TextDirection.ltr;

    final bubbleColor = isUser ? config.accentColor : Colors.white;
    final textColor = isUser ? Colors.white : const Color(0xFF1F2530);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment:
            isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment:
                isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (!isUser) ...[
                CircleAvatar(
                  radius: 14,
                  backgroundColor: config.primaryColor,
                  child: const Icon(Icons.support_agent,
                      size: 16, color: Colors.white),
                ),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: Container(
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.of(context).size.width * 0.75,
                  ),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: bubbleColor,
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(16),
                      topRight: const Radius.circular(16),
                      bottomLeft: Radius.circular(isUser ? 16 : 4),
                      bottomRight: Radius.circular(isUser ? 4 : 16),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: message.isStreaming && message.content.isEmpty
                      ? TypingIndicator(color: config.primaryColor)
                      : Directionality(
                          textDirection: contentDirection,
                          child: SelectableText(
                            message.content,
                            style: TextStyle(
                              color: textColor,
                              fontSize: 15,
                              height: 1.35,
                            ),
                          ),
                        ),
                ),
              ),
            ],
          ),

          // ---- Rich cards from metadata ----
          if (products.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: ProductCardsRow(
                products: products,
                accentColor: config.accentColor,
                onTap: config.onProductTap,
              ),
            ),
          if (order != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: OrderCard(
                order: order,
                l10n: l10n,
                primaryColor: config.primaryColor,
                onTap: config.onOrderTap,
              ),
            ),
          if (support != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: SupportCard(
                support: support,
                l10n: l10n,
                primaryColor: config.primaryColor,
              ),
            ),
        ],
      ),
    );
  }
}
