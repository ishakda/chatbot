import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Configuration for the Sahla chatbot module.
class SahlaChatConfig {
  /// Your existing Supabase client (usually `Supabase.instance.client`).
  final SupabaseClient supabase;

  /// Your Supabase project URL, e.g. https://abcdefgh.supabase.co
  final String supabaseUrl;

  /// Your Supabase anon (public) key — same one the app already uses.
  final String supabaseAnonKey;

  /// Edge Function name (change only if you renamed the function).
  final String functionName;

  /// UI + preferred bot language: 'fr' | 'ar' | 'en'.
  final String language;

  /// Bot display name (defaults per language when null).
  final String? botName;

  /// Main brand color of the chat UI.
  final Color primaryColor;

  /// Accent used for user bubbles / send button.
  final Color accentColor;

  /// Called when the user taps a recommended product card.
  /// Wire this to your product details navigation.
  final void Function(String productId)? onProductTap;

  /// Called when the user taps an order status card.
  final void Function(String orderId)? onOrderTap;

  /// Optional: resume an existing conversation.
  final String? conversationId;

  const SahlaChatConfig({
    required this.supabase,
    required this.supabaseUrl,
    required this.supabaseAnonKey,
    this.functionName = 'sahla-agent',
    this.language = 'fr',
    this.botName,
    this.primaryColor = const Color(0xFF00796B), // teal — adapt to Sahla brand
    this.accentColor = const Color(0xFFFF7A00), // marketplace orange
    this.onProductTap,
    this.onOrderTap,
    this.conversationId,
  });

  Uri get agentEndpoint =>
      Uri.parse('$supabaseUrl/functions/v1/$functionName');
}
