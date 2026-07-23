/// Sahla Chatbot — open-source AI assistant module for the Sahla
/// marketplace app.
///
/// Quick start:
/// ```dart
/// import 'package:sahla_chatbot/sahla_chatbot.dart';
///
/// Navigator.push(context, MaterialPageRoute(
///   builder: (_) => SahlaChatScreen(
///     config: SahlaChatConfig(
///       supabase: Supabase.instance.client,
///       supabaseUrl: 'https://YOUR-PROJECT.supabase.co',
///       supabaseAnonKey: 'YOUR_ANON_KEY',
///       language: 'fr', // 'fr' | 'ar' | 'en'
///       onProductTap: (productId) {
///         // TODO: navigate to your product details page
///       },
///     ),
///   ),
/// ));
/// ```
library sahla_chatbot;

export 'src/config.dart';
export 'src/models.dart';
export 'src/chat_service.dart';
export 'src/l10n.dart';
export 'src/ui/chat_screen.dart';
