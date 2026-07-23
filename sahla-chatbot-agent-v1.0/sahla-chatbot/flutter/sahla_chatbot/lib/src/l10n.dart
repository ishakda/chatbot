import 'package:flutter/material.dart';

/// A starter quick-reply chip.
class QuickReplyOption {
  final String label;
  final String message;
  const QuickReplyOption(this.label, this.message);
}

/// Minimal self-contained localization for the chat UI (fr / ar / en).
/// No codegen, no extra dependencies — just edit the maps.
class ChatL10n {
  final String language;
  const ChatL10n(this.language);

  bool get isRtl => language == 'ar';
  TextDirection get direction => isRtl ? TextDirection.rtl : TextDirection.ltr;

  String _t(Map<String, String> values) =>
      values[language] ?? values['fr'] ?? values.values.first;

  String get botName => _t({
        'fr': 'Assistant Sahla',
        'ar': 'مساعد سهلة',
        'en': 'Sahla Assistant',
      });

  String get online => _t({'fr': 'En ligne', 'ar': 'متصل', 'en': 'Online'});

  String get inputHint => _t({
        'fr': 'Écrivez votre message…',
        'ar': 'اكتب رسالتك…',
        'en': 'Type your message…',
      });

  String get welcome => _t({
        'fr':
            'Salam ! 👋 Je suis l\'assistant Sahla. Je peux suivre vos commandes, trouver des produits, répondre à vos questions (livraison, paiement, retours) et vous aider à vendre. Comment puis-je vous aider ?',
        'ar':
            'سلام! 👋 أنا مساعد سهلة. نقدر نتبع طلباتك، نلقى لك منتجات، نجاوبك على أسئلتك (التوصيل، الدفع، الإرجاع) ونعاونك تبيع. كيفاش نقدر نعاونك؟',
        'en':
            'Salam! 👋 I\'m the Sahla assistant. I can track your orders, find products, answer questions (delivery, payment, returns) and help you sell. How can I help?',
      });

  List<QuickReplyOption> get starters => language == 'ar'
      ? const [
          QuickReplyOption('📦 وين وصلت طلبيتي؟', 'وين وصلت طلبيتي؟'),
          QuickReplyOption('🔍 نحوس على منتج', 'نحوس على منتج'),
          QuickReplyOption('🚚 التوصيل والدفع', 'كيفاش يتم التوصيل والدفع؟'),
          QuickReplyOption('🏪 كيفاش نبيع؟', 'كيفاش نبيع على سهلة؟'),
        ]
      : language == 'en'
          ? const [
              QuickReplyOption('📦 Where is my order?', 'Where is my order?'),
              QuickReplyOption('🔍 Find a product', 'I\'m looking for a product'),
              QuickReplyOption('🚚 Delivery & payment', 'How do delivery and payment work?'),
              QuickReplyOption('🏪 How to sell?', 'How can I sell on Sahla?'),
            ]
          : const [
              QuickReplyOption('📦 Où est ma commande ?', 'Où est ma commande ?'),
              QuickReplyOption('🔍 Chercher un produit', 'Je cherche un produit'),
              QuickReplyOption('🚚 Livraison & paiement', 'Comment fonctionnent la livraison et le paiement ?'),
              QuickReplyOption('🏪 Comment vendre ?', 'Comment vendre sur Sahla ?'),
            ];

  String statusFor(String tool) {
    switch (tool) {
      case 'search_products':
        return _t({
          'fr': '🔍 Recherche de produits…',
          'ar': '🔍 جارٍ البحث عن المنتجات…',
          'en': '🔍 Searching products…',
        });
      case 'get_order_status':
        return _t({
          'fr': '📦 Vérification de vos commandes…',
          'ar': '📦 جارٍ التحقق من طلباتك…',
          'en': '📦 Checking your orders…',
        });
      case 'search_faqs':
        return _t({
          'fr': '📚 Recherche d\'informations…',
          'ar': '📚 جارٍ البحث عن المعلومات…',
          'en': '📚 Looking up information…',
        });
      case 'escalate_to_support':
        return _t({
          'fr': '👤 Transfert au support…',
          'ar': '👤 جارٍ التحويل إلى الدعم…',
          'en': '👤 Escalating to support…',
        });
      default:
        return _t({
          'fr': 'Assistant écrit…',
          'ar': 'المساعد يكتب…',
          'en': 'Assistant is typing…',
        });
    }
  }

  String get errorGeneric => _t({
        'fr': 'Oups, une erreur est survenue. Veuillez réessayer. 🙏',
        'ar': 'عذراً، حدث خطأ. يرجى إعادة المحاولة. 🙏',
        'en': 'Oops, something went wrong. Please try again. 🙏',
      });

  String get notLoggedIn => _t({
        'fr': 'Veuillez vous connecter pour utiliser l\'assistant.',
        'ar': 'يرجى تسجيل الدخول لاستعمال المساعد.',
        'en': 'Please log in to use the assistant.',
      });

  String get supportCardTitle => _t({
        'fr': 'Contacter le support Sahla',
        'ar': 'تواصل مع دعم سهلة',
        'en': 'Contact Sahla support',
      });

  String get copied => _t({'fr': 'Copié !', 'ar': 'تم النسخ!', 'en': 'Copied!'});

  String get orderCardTitle =>
      _t({'fr': 'Commande', 'ar': 'الطلب', 'en': 'Order'});

  String orderStatusLabel(String status) {
    const map = {
      'pending': {'fr': 'En attente', 'ar': 'قيد الانتظار', 'en': 'Pending'},
      'confirmed': {'fr': 'Confirmée', 'ar': 'مؤكد', 'en': 'Confirmed'},
      'processing': {'fr': 'En préparation', 'ar': 'قيد التحضير', 'en': 'Processing'},
      'shipped': {'fr': 'Expédiée', 'ar': 'تم الشحن', 'en': 'Shipped'},
      'delivering': {'fr': 'En livraison', 'ar': 'قيد التوصيل', 'en': 'Out for delivery'},
      'delivered': {'fr': 'Livrée', 'ar': 'تم التوصيل', 'en': 'Delivered'},
      'cancelled': {'fr': 'Annulée', 'ar': 'ملغى', 'en': 'Cancelled'},
      'returned': {'fr': 'Retournée', 'ar': 'تم الإرجاع', 'en': 'Returned'},
    };
    final entry = map[status.toLowerCase()];
    if (entry == null) return status;
    return entry[language] ?? entry['fr']!;
  }
}
