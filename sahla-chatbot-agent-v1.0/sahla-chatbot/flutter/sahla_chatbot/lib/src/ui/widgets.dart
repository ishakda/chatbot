import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n.dart';
import '../models.dart';

// ============================================================
// Typing indicator (three pulsing dots)
// ============================================================
class TypingIndicator extends StatefulWidget {
  final Color color;
  const TypingIndicator({super.key, required this.color});

  @override
  State<TypingIndicator> createState() => _TypingIndicatorState();
}

class _TypingIndicatorState extends State<TypingIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller =
        AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))
          ..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (i) {
            final phase = _controller.value * 2 * math.pi - i * 0.9;
            final opacity = 0.35 + 0.65 * (0.5 + 0.5 * math.sin(phase));
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2.5, vertical: 4),
              child: Opacity(
                opacity: opacity.clamp(0.0, 1.0),
                child: Container(
                  width: 7,
                  height: 7,
                  decoration:
                      BoxDecoration(color: widget.color, shape: BoxShape.circle),
                ),
              ),
            );
          }),
        );
      },
    );
  }
}

// ============================================================
// Status row ("Searching products…")
// ============================================================
class StatusRow extends StatelessWidget {
  final String text;
  final Color color;
  const StatusRow({super.key, required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      child: Row(
        children: [
          SizedBox(
            width: 12,
            height: 12,
            child: CircularProgressIndicator(strokeWidth: 2, color: color),
          ),
          const SizedBox(width: 8),
          Text(
            text,
            style: TextStyle(
              fontSize: 12.5,
              color: Colors.grey.shade600,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// Quick reply chips (conversation starters)
// ============================================================
class QuickReplies extends StatelessWidget {
  final List<QuickReplyOption> options;
  final Color color;
  final void Function(String message) onTap;

  const QuickReplies({
    super.key,
    required this.options,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: options
            .map((o) => ActionChip(
                  label: Text(o.label,
                      style: TextStyle(fontSize: 13, color: color)),
                  backgroundColor: color.withOpacity(0.08),
                  side: BorderSide(color: color.withOpacity(0.35)),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20)),
                  onPressed: () => onTap(o.message),
                ))
            .toList(),
      ),
    );
  }
}

// ============================================================
// Input bar
// ============================================================
class ChatInputBar extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final bool enabled;
  final Color accentColor;
  final void Function(String text) onSend;

  const ChatInputBar({
    super.key,
    required this.controller,
    required this.hint,
    required this.enabled,
    required this.accentColor,
    required this.onSend,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 8,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: controller,
                enabled: enabled,
                minLines: 1,
                maxLines: 4,
                textInputAction: TextInputAction.send,
                onSubmitted: enabled ? onSend : null,
                decoration: InputDecoration(
                  hintText: hint,
                  isDense: true,
                  filled: true,
                  fillColor: const Color(0xFFF2F3F7),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Material(
              color: enabled ? accentColor : Colors.grey.shade400,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: enabled ? () => onSend(controller.text) : null,
                child: const Padding(
                  padding: EdgeInsets.all(11),
                  child: Icon(Icons.send_rounded, color: Colors.white, size: 21),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// Order status card
// ============================================================
class OrderCard extends StatelessWidget {
  final OrderCardData order;
  final ChatL10n l10n;
  final Color primaryColor;
  final void Function(String orderId)? onTap;

  const OrderCard({
    super.key,
    required this.order,
    required this.l10n,
    required this.primaryColor,
    this.onTap,
  });

  static const Map<String, Color> _statusColors = {
    'pending': Color(0xFFF59E0B),
    'confirmed': Color(0xFF3B82F6),
    'processing': Color(0xFF6366F1),
    'shipped': Color(0xFF8B5CF6),
    'delivering': Color(0xFFF97316),
    'delivered': Color(0xFF22C55E),
    'cancelled': Color(0xFFEF4444),
    'returned': Color(0xFF6B7280),
  };

  @override
  Widget build(BuildContext context) {
    final statusColor =
        _statusColors[order.status.toLowerCase()] ?? primaryColor;
    final date = order.createdAt;
    final dateText = date == null
        ? ''
        : '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
    final shortId =
        order.id.length > 8 ? '${order.id.substring(0, 8)}…' : order.id;

    return GestureDetector(
      onTap: onTap == null ? null : () => onTap!(order.id),
      child: Container(
        width: 260,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: statusColor.withOpacity(0.4)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.inventory_2_outlined, size: 18, color: statusColor),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    '${l10n.orderCardTitle} #$shortId',
                    style: const TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 13.5),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    l10n.orderStatusLabel(order.status),
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const Spacer(),
                if (order.total != null)
                  Text(
                    formatPrice(order.total, currency: order.currency),
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 13),
                  ),
              ],
            ),
            if (dateText.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                dateText,
                style: TextStyle(fontSize: 11.5, color: Colors.grey.shade600),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ============================================================
// Support contact card (after escalation)
// ============================================================
class SupportCard extends StatelessWidget {
  final SupportInfo support;
  final ChatL10n l10n;
  final Color primaryColor;

  const SupportCard({
    super.key,
    required this.support,
    required this.l10n,
    required this.primaryColor,
  });

  void _copy(BuildContext context, String value) {
    Clipboard.setData(ClipboardData(text: value));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l10n.copied), duration: const Duration(seconds: 1)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 280,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: primaryColor.withOpacity(0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: primaryColor.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.headset_mic_outlined, size: 18, color: primaryColor),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  l10n.supportCardTitle,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13.5,
                    color: primaryColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _contactRow(context, Icons.email_outlined, support.email),
          const SizedBox(height: 4),
          _contactRow(context, Icons.phone_outlined, support.phone),
        ],
      ),
    );
  }

  Widget _contactRow(BuildContext context, IconData icon, String value) {
    if (value.isEmpty) return const SizedBox.shrink();
    return Row(
      children: [
        Icon(icon, size: 15, color: Colors.grey.shade700),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(fontSize: 13),
            overflow: TextOverflow.ellipsis,
            textDirection: TextDirection.ltr,
          ),
        ),
        InkWell(
          onTap: () => _copy(context, value),
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: Icon(Icons.copy_rounded, size: 15, color: Colors.grey.shade600),
          ),
        ),
      ],
    );
  }
}
