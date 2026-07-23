-- ============================================================
-- Sahla Chatbot Agent — Migration 003: Seed FAQ content (FR/AR)
-- ------------------------------------------------------------
-- ⚠️ IMPORTANT — EDIT BEFORE GOING LIVE ⚠️
-- These are sensible STARTER answers for an Algerian marketplace.
-- Review every answer and adapt it to Sahla's REAL policies
-- (delivery times, fees, return window, commissions...).
-- After any edit, re-run the `embed-faqs` function (see docs).
-- ============================================================

insert into public.chatbot_faqs (category, question_fr, question_ar, answer_fr, answer_ar) values

-- ------------------------- DELIVERY -------------------------
('delivery',
 $q$Quels sont les délais de livraison ?$q$,
 $q$ما هي مدة التوصيل؟$q$,
 $q$La livraison prend généralement de 2 à 7 jours ouvrables selon votre wilaya. Les grandes villes (Alger, Oran, Constantine…) sont livrées plus rapidement. Vous recevez une notification à chaque étape de votre commande. 🚚$q$,
 $q$يستغرق التوصيل عادةً من 2 إلى 7 أيام عمل حسب ولايتك. المدن الكبرى (الجزائر، وهران، قسنطينة...) يصلها الطلب أسرع. ستصلك إشعارات في كل مرحلة من مراحل طلبك. 🚚$q$),

('delivery',
 $q$Livrez-vous dans toute l'Algérie ?$q$,
 $q$هل التوصيل متوفر في جميع الولايات؟$q$,
 $q$Oui ! Sahla livre dans les 58 wilayas d'Algérie, à domicile ou en point relais (stop desk) selon la disponibilité dans votre région.$q$,
 $q$نعم! سهلة توصل إلى 58 ولاية عبر الوطن، إما إلى باب المنزل أو إلى مكتب التوصيل (Stop Desk) حسب المتوفر في منطقتك.$q$),

('delivery',
 $q$Combien coûtent les frais de livraison ?$q$,
 $q$كم هي تكلفة التوصيل؟$q$,
 $q$Les frais de livraison dépendent de votre wilaya, du vendeur et du mode de livraison (domicile ou stop desk). Le montant exact est toujours affiché au moment de confirmer votre commande, avant tout engagement.$q$,
 $q$تكلفة التوصيل تختلف حسب الولاية والبائع وطريقة التوصيل (منزل أو مكتب). يظهر لك المبلغ الدقيق دائماً عند تأكيد الطلب وقبل أي التزام.$q$),

('delivery',
 $q$Comment suivre ma commande ?$q$,
 $q$كيف أتابع طلبي؟$q$,
 $q$Ouvrez « Mes commandes » dans l'application pour voir le statut en temps réel (confirmée, expédiée, livrée). Vous pouvez aussi me demander directement ici : « Où est ma commande ? » et je vérifie pour vous. 📦$q$,
 $q$ادخل إلى «طلباتي» في التطبيق لمتابعة حالة الطلب لحظة بلحظة (مؤكد، تم الشحن، تم التوصيل). يمكنك أيضاً أن تسألني هنا مباشرة: «وين وصلت طلبيتي؟» وأنا نتحقق لك. 📦$q$),

-- ------------------------- PAYMENT --------------------------
('payment',
 $q$Quels sont les moyens de paiement acceptés ?$q$,
 $q$ما هي طرق الدفع المتوفرة؟$q$,
 $q$Le paiement à la livraison (cash à la réception) est disponible sur la plupart des commandes. D'autres moyens de paiement peuvent être proposés selon le vendeur et seront affichés au moment du paiement. 💳$q$,
 $q$الدفع عند الاستلام (كاش عند التوصيل) متوفر في أغلب الطلبات. قد تتوفر طرق دفع أخرى حسب البائع وستظهر لك عند إتمام الطلب. 💳$q$),

('payment',
 $q$Le paiement est-il sécurisé ?$q$,
 $q$هل الدفع آمن؟$q$,
 $q$Oui. Achetez uniquement via l'application, auprès de vendeurs vérifiés. Ne payez jamais en dehors de Sahla et ne partagez jamais vos informations bancaires dans une discussion privée.$q$,
 $q$نعم. اشترِ فقط عبر التطبيق ومن بائعين موثّقين. لا تدفع أبداً خارج تطبيق سهلة ولا تشارك معلوماتك البنكية في أي محادثة خاصة.$q$),

('payment',
 $q$Comment fonctionne le paiement à la livraison ?$q$,
 $q$كيف يعمل الدفع عند الاستلام؟$q$,
 $q$C'est simple : vous commandez, et vous payez en espèces au livreur quand le colis arrive. Vérifiez toujours votre colis à la réception avant de payer.$q$,
 $q$الأمر بسيط: تطلب المنتج، وتدفع كاش للموصّل عند وصول الطرد. تأكد دائماً من حالة الطرد عند الاستلام قبل الدفع.$q$),

-- ------------------------- RETURNS --------------------------
('returns',
 $q$Comment retourner un produit ?$q$,
 $q$كيف أرجع منتجاً؟$q$,
 $q$Contactez d'abord le vendeur via le chat de l'application dans les jours qui suivent la réception pour trouver une solution (échange, remboursement). Si aucun accord n'est trouvé, notre équipe support peut intervenir — demandez-moi de vous mettre en relation.$q$,
 $q$تواصل أولاً مع البائع عبر الدردشة في التطبيق خلال الأيام الأولى بعد الاستلام لإيجاد حل (استبدال أو استرجاع). إذا لم تصلوا إلى اتفاق، يمكن لفريق الدعم التدخل — فقط اطلب مني تحويلك إليهم.$q$),

('returns',
 $q$J'ai reçu un produit endommagé ou différent de l'annonce, que faire ?$q$,
 $q$استلمت منتجاً تالفاً أو مختلفاً عن الإعلان، ماذا أفعل؟$q$,
 $q$Désolé pour ce désagrément ! Prenez des photos claires du produit et de l'emballage, puis signalez le problème au vendeur via le chat dans les 48h après réception. En cas de litige, le support Sahla tranchera. 📸$q$,
 $q$نعتذر عن هذا الإزعاج! التقط صوراً واضحة للمنتج والتغليف، ثم أبلغ البائع عبر الدردشة خلال 48 ساعة من الاستلام. وفي حالة النزاع، فريق دعم سهلة يتدخل للفصل في الموضوع. 📸$q$),

('returns',
 $q$Puis-je annuler ma commande ?$q$,
 $q$هل يمكنني إلغاء طلبي؟$q$,
 $q$Oui, tant que la commande n'a pas encore été expédiée. Allez dans « Mes commandes » ou contactez rapidement le vendeur. Une fois expédiée, il faudra passer par la procédure de retour.$q$,
 $q$نعم، ما دام الطلب لم يُشحن بعد. ادخل إلى «طلباتي» أو تواصل بسرعة مع البائع. أما إذا شُحن الطلب، فيجب المرور عبر إجراءات الإرجاع.$q$),

-- ------------------------- ACCOUNT --------------------------
('account',
 $q$Comment créer un compte ou modifier mes informations ?$q$,
 $q$كيف أنشئ حساباً أو أعدّل معلوماتي؟$q$,
 $q$Créez un compte en quelques secondes avec votre numéro de téléphone ou email depuis l'écran d'accueil. Pour modifier vos informations (nom, adresse, téléphone), allez dans « Profil » → « Paramètres ».$q$,
 $q$أنشئ حساباً في ثوانٍ برقم هاتفك أو بريدك الإلكتروني من الشاشة الرئيسية. ولتعديل معلوماتك (الاسم، العنوان، الهاتف) ادخل إلى «الملف الشخصي» ← «الإعدادات».$q$),

('account',
 $q$J'ai oublié mon mot de passe, que faire ?$q$,
 $q$نسيت كلمة المرور، ماذا أفعل؟$q$,
 $q$Sur l'écran de connexion, appuyez sur « Mot de passe oublié » et suivez les instructions envoyées par email ou SMS pour le réinitialiser en toute sécurité.$q$,
 $q$في شاشة تسجيل الدخول، اضغط على «نسيت كلمة المرور» واتبع التعليمات التي تصلك عبر البريد أو الرسالة القصيرة لإعادة تعيينها بأمان.$q$),

-- ------------------------- SELLER ---------------------------
('seller',
 $q$Comment vendre sur Sahla ?$q$,
 $q$كيف أبيع على سهلة؟$q$,
 $q$C'est facile ! 1) Créez votre compte. 2) Activez votre profil vendeur depuis « Profil ». 3) Complétez la vérification vendeur. 4) Publiez vos annonces avec le bouton « + ». Particuliers et professionnels sont les bienvenus. 🏪$q$,
 $q$الأمر سهل! 1) أنشئ حسابك. 2) فعّل وضع البائع من «الملف الشخصي». 3) أكمل عملية توثيق البائع. 4) انشر إعلاناتك بزر «+». المنصة مفتوحة للأفراد والمحترفين. 🏪$q$),

('seller',
 $q$Comment publier une bonne annonce ?$q$,
 $q$كيف أنشر إعلاناً ناجحاً؟$q$,
 $q$Appuyez sur « + », ajoutez 3 à 5 photos claires et réelles du produit, un titre précis, une description honnête, le bon prix et la bonne catégorie. Les annonces complètes avec de vraies photos se vendent beaucoup plus vite ! 📷$q$,
 $q$اضغط على «+»، أضف من 3 إلى 5 صور واضحة وحقيقية للمنتج، عنواناً دقيقاً، وصفاً صادقاً، سعراً مناسباً والفئة الصحيحة. الإعلانات المكتملة بصور حقيقية تُباع أسرع بكثير! 📷$q$),

('seller',
 $q$Vendre sur Sahla est-il gratuit ? Y a-t-il des commissions ?$q$,
 $q$هل البيع على سهلة مجاني؟ هل توجد عمولات؟$q$,
 $q$La publication d'annonces est gratuite. Les conditions de commission éventuelles sont détaillées dans les conditions vendeur en vigueur dans l'application. (Vendeur pro ? Contactez-nous pour les offres boutiques.)$q$,
 $q$نشر الإعلانات مجاني. أما تفاصيل العمولات (إنوُجدت) فهي موضحة في شروط البائع المعمول بها داخل التطبيق. (بائع محترف؟ تواصل معنا لعروض المتاجر.)$q$),

('seller',
 $q$Comment fonctionne la vérification des vendeurs ?$q$,
 $q$كيف تتم عملية توثيق البائعين؟$q$,
 $q$Pour protéger les acheteurs, chaque vendeur passe une vérification d'identité. Soumettez vos documents depuis votre profil vendeur ; la validation prend généralement de 24 à 72h. Une fois validé, vous obtenez le badge « Vendeur vérifié ». ✅$q$,
 $q$لحماية المشترين، يمر كل بائع بعملية توثيق للهوية. أرسل وثائقك من ملفك كبائع، وتستغرق المصادقة عادة من 24 إلى 72 ساعة. بعد القبول تحصل على شارة «بائع موثّق». ✅$q$),

('seller',
 $q$Des conseils pour vendre plus vite ?$q$,
 $q$نصائح للبيع بسرعة؟$q$,
 $q$Oui ! Répondez vite aux messages, soignez vos photos, fixez des prix réalistes, utilisez le fil vidéo pour montrer vos produits en action, et demandez des avis à vos clients satisfaits. ⭐$q$,
 $q$نعم! رد بسرعة على الرسائل، اهتم بجودة الصور، ضع أسعاراً واقعية، استعمل خاصية الفيديو لعرض منتجاتك، واطلب تقييمات من زبائنك الراضين. ⭐$q$),

-- ------------------------- GENERAL --------------------------
('general',
 $q$C'est quoi Sahla ?$q$,
 $q$ما هو تطبيق سهلة؟$q$,
 $q$Sahla est une marketplace algérienne moderne : achetez et vendez facilement partout en Algérie — smartphones, mode, maison, électroménager, beauté et bien plus. Vendeurs vérifiés, paiement à la livraison et livraison dans les 58 wilayas. 🇩🇿$q$,
 $q$سهلة هي منصة تسوق جزائرية عصرية: بيع وشراء بكل سهولة في جميع أنحاء الجزائر — هواتف، موضة، أثاث، أجهزة كهرومنزلية، جمال وأكثر. بائعون موثّقون، دفع عند الاستلام، وتوصيل إلى 58 ولاية. 🇩🇿$q$),

('general',
 $q$Comment contacter le support Sahla ?$q$,
 $q$كيف أتواصل مع دعم سهلة؟$q$,
 $q$Vous pouvez me demander de transférer votre problème au support directement ici. Sinon : email support@sahla-dz.online ou téléphone +213 542 83 40 13. Notre équipe vous répondra rapidement. 🤝$q$,
 $q$يمكنك أن تطلب مني تحويل مشكلتك إلى فريق الدعم مباشرة من هنا. أو راسلنا عبر البريد support@sahla-dz.online أو الهاتف +213 542 83 40 13 وسنرد عليك بسرعة. 🤝$q$);
