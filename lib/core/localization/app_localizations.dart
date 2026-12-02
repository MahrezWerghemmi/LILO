import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

class AppLocalizations {
  AppLocalizations(this.locale);
  final Locale locale;
  static const supportedLocales = [Locale('en'), Locale('fr'), Locale('ar')];
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates = [
    _LiloDelegate(),
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate
  ];
  static AppLocalizations of(BuildContext c) =>
      Localizations.of<AppLocalizations>(c, AppLocalizations)!;
  static const data = {
    'en': {
      'home': 'Home',
      'timer': 'Timer',
      'planner': 'Planner',
      'stats': 'Stats',
      'profile': 'You',
      'good': 'Good morning,',
      'welcome': 'Ready for a little progress today?',
      'focusToday': "Today's focus",
      'start': 'Start focusing',
      'yourWeek': 'Your week',
      'rooms': 'Study rooms',
      'seeAll': 'See all',
      'challenge': 'Your challenge',
      'challengeSub': 'A little friendly competition goes a long way.',
      'focus': 'Focus mode',
      'break': 'Break',
      'chooseScene': 'Choose your scene',
      'quote': 'Small steps make big days.',
      'todayPlan': 'Today’s plan',
      'add': 'Add task',
      'upNext': 'UP NEXT',
      'done': 'Done',
      'statsTitle': 'Your progress',
      'total': 'Total study time',
      'longest': 'Longest session',
      'goal': 'Daily goal',
      'roomsTitle': 'Find your study spot',
      'public': 'Public rooms',
      'private': 'Private rooms',
      'profileTitle': 'Your little corner',
      'settings': 'Settings',
      'language': 'Language',
      'dark': 'Dark mode',
      'english': 'English',
      'french': 'Français',
      'quiet': 'Quiet library',
      'cafe': 'Cozy café',
      'night': 'Night owls',
      'students': 'studying',
      'keep': 'You’re doing great. Keep going!'
    },
    'fr': {
      'home': 'Accueil',
      'timer': 'Minuteur',
      'planner': 'Planning',
      'stats': 'Stats',
      'profile': 'Moi',
      'good': 'Bonjour,',
      'welcome': 'Prêt à faire un petit progrès aujourd’hui ?',
      'focusToday': 'Objectif du jour',
      'start': 'Se concentrer',
      'yourWeek': 'Ta semaine',
      'rooms': 'Salles d’étude',
      'seeAll': 'Voir tout',
      'challenge': 'Ton défi',
      'challengeSub': 'Un peu de compétition amicale, ça motive !',
      'focus': 'Concentration',
      'break': 'Pause',
      'chooseScene': 'Choisis ton ambiance',
      'quote': 'Les petits pas font les grandes journées.',
      'todayPlan': 'Planning du jour',
      'add': 'Ajouter',
      'upNext': 'À SUIVRE',
      'done': 'Terminé',
      'statsTitle': 'Tes progrès',
      'total': 'Temps total',
      'longest': 'Plus longue session',
      'goal': 'Objectif quotidien',
      'roomsTitle': 'Trouve ton espace',
      'public': 'Salles publiques',
      'private': 'Salles privées',
      'profileTitle': 'Ton petit univers',
      'settings': 'Paramètres',
      'language': 'Langue',
      'dark': 'Mode sombre',
      'english': 'English',
      'french': 'Français',
      'arabic': 'العربية',
      'quiet': 'Bibliothèque calme',
      'cafe': 'Café cosy',
      'night': 'Oiseaux de nuit',
      'students': 'étudient',
      'keep': 'Tu avances super bien. Continue !'
    },
    'ar': {
      'home': 'الرئيسية',
      'timer': 'المؤقّت',
      'planner': 'المخطط',
      'stats': 'الإحصاءات',
      'profile': 'حسابي',
      'good': 'مرحباً،',
      'welcome': 'هل أنت مستعد لإنجاز شيء بسيط اليوم؟',
      'focusToday': 'تركيز اليوم',
      'start': 'ابدأ التركيز',
      'yourWeek': 'أسبوعك',
      'rooms': 'غرف الدراسة',
      'seeAll': 'عرض الكل',
      'challenge': 'تحدّيك',
      'challengeSub': 'التحديات مع الأصدقاء تمنحك حافزاً إضافياً.',
      'focus': 'تركيز',
      'break': 'استراحة',
      'chooseScene': 'اختر الأجواء',
      'quote': 'الخطوات الصغيرة تصنع أياماً عظيمة.',
      'todayPlan': 'خطة اليوم',
      'add': 'إضافة مهمة',
      'upNext': 'التالي',
      'done': 'مكتمل',
      'statsTitle': 'تقدّمك',
      'total': 'إجمالي وقت الدراسة',
      'longest': 'أطول جلسة',
      'goal': 'الهدف اليومي',
      'roomsTitle': 'مساحات الدراسة',
      'public': 'غرف عامة',
      'private': 'غرف خاصة',
      'profileTitle': 'ملفك الشخصي',
      'settings': 'الإعدادات',
      'language': 'اللغة',
      'dark': 'الوضع الداكن',
      'english': 'الإنجليزية',
      'french': 'الفرنسية',
      'arabic': 'العربية',
      'quiet': 'مكتبة هادئة',
      'cafe': 'مقهى مريح',
      'night': 'سهران للدراسة',
      'students': 'يدرسون',
      'keep': 'أحسنت، واصل التقدّم!'
    }
  };
  String text(String k) => data[locale.languageCode]?[k] ?? data['en']![k] ?? k;
}

class _LiloDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _LiloDelegate();
  @override
  bool isSupported(Locale l) => ['en', 'fr', 'ar'].contains(l.languageCode);
  @override
  Future<AppLocalizations> load(Locale l) async => AppLocalizations(l);
  @override
  bool shouldReload(_LiloDelegate old) => false;
}

extension LiloStrings on BuildContext {
  String tr(String k) => AppLocalizations.of(this).text(k);
}
