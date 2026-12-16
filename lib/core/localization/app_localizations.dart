import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum AppLanguage { sorani, badini, arabic, english }

class AppController extends ChangeNotifier {
  AppLanguage _language = AppLanguage.sorani;
  bool _isDark = false;

  AppLanguage get language => _language;
  bool get isDark => _isDark;
  bool get isRtl => _language != AppLanguage.english;

  AppController() {
    _loadPrefs();
  }

  Future<void> _loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final langIndex = prefs.getInt('app_lang') ?? 0;
    _language = AppLanguage.values[langIndex.clamp(0, 3)];
    _isDark = prefs.getBool('app_dark') ?? false;
    notifyListeners();
  }

  Future<void> setLanguage(AppLanguage lang) async {
    _language = lang;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('app_lang', lang.index);
    notifyListeners();
  }

  Future<void> setDark(bool value) async {
    _isDark = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('app_dark', value);
    notifyListeners();
  }

  Future<void> toggleTheme(bool dark) async {
    _isDark = dark;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('app_dark', dark);
    notifyListeners();
  }

  String t(String key) =>
      _dict[_language]?[key] ?? _dict[AppLanguage.sorani]?[key] ?? key;

  static const Map<AppLanguage, Map<String, String>> _dict = {
    AppLanguage.sorani: {
      'app_title': 'هاوار هاتن - ئاکرێ',
      'tab_sos': 'فریاکەوتن',
      'tab_blood': 'خوێن',
      'tab_map': 'نەخشە',
      'tab_services': 'خزمەتگوزاری',
      'tab_profile': 'پڕۆفایل',
      'sos_subtitle': 'لە کاتی مەترسیدا پەنجەت لەسەر دوگمەکە ڕابگرە',
      'sos_hold': 'بۆ ١.٥ چرکە ڕایبگرە',
      'sos_sms': 'ناردنی SMS بە کۆردیناتی GPS (بێ ئینتەرنێت)',
      'night_on': 'ڕاگرتنی ڕووناکی و زەنگی شەو',
      'night_off': 'دۆخی ڕووناکی و زەنگی هۆشداری بۆ شەو',
      'medical_card': 'کارتی پزیشکیی دیجیتاڵی',
      'ice_contact': 'پەیوەندیی خێرا (ICE)',
      'language': 'زمانی بەرنامە',
      'dark_mode': 'دۆخی تاریک',
      'admin_panel': 'پانێڵی ئەدمین',
      'pharmacies': 'دەرمانخانەکان',
      'emergency_nums': 'ژمارە بەپەلەکان',
      'missing_help': 'ونبووان و هاوکاری',
      'first_aid': 'فریاگوزاری',
      'send_suggestion': 'ناردنی پێشنیار یان ژمارەی خزمەتگوزاری',
      'check_update': 'پشکنینی ئەپدەیتی نوێ',
      'about_app': 'دەربارەی ئەپ و مەرجەکانی بەکارهێنان',
      'developed_by': 'دروستکراوە لەلایەن',
      'developer_name': 'Hamza Yasir Mohammed',
    },
    AppLanguage.badini: {
      'app_title': 'هاوار هاتن - ئاکرێ',
      'tab_sos': 'هاوارهاتن',
      'tab_blood': 'خوین',
      'tab_map': 'نەخشە',
      'tab_services': 'خزمەتگوزاری',
      'tab_profile': 'پرۆفایل',
      'sos_subtitle': 'د دەمێ مەترسیێ دا تبلێ خۆ ل سەر دوگمێ بگرە',
      'sos_hold': 'بۆ ١.٥ چرکان بگرە',
      'sos_sms': 'هنارتنا SMS ب شوینێ GPS (بێ ئینتەرنێت)',
      'night_on': 'ڕاوەستاندنا ڕۆناهی و زەنگا شەڤێ',
      'night_off': 'دۆخێ ڕۆناهی و زەنگا هۆشداریێ بۆ شەڤێ',
      'medical_card': 'کارتا پزیشکی یا دیجیتاڵی',
      'ice_contact': 'پەیوەندییا بلەز (ICE)',
      'language': 'زمانێ بەرنامەی',
      'dark_mode': 'دۆخێ تاری',
      'admin_panel': 'پانێلا ئەدمینی',
      'pharmacies': 'دەرمانخانە',
      'emergency_nums': 'ژمارێن بلەز',
      'missing_help': 'بەرزەبوویی و هاریکاری',
      'first_aid': 'فریاگوزاری',
      'send_suggestion': 'هنارتنا پێشنیار یان ژمارا خزمەتگوزاریێ',
      'check_update': 'پشکنینا ئەپدەیتا نوی',
      'about_app': 'دەربارەی ئەپی و مەرجێن بکارئینانێ',
      'developed_by': 'هاتییە دروستکرن ژ لایێ',
      'developer_name': 'Hamza Yasir Mohammed',
    },
    AppLanguage.arabic: {
      'app_title': 'هاوار هاتن - عقرة',
      'tab_sos': 'طوارئ',
      'tab_blood': 'الدم',
      'tab_map': 'الخريطة',
      'tab_services': 'الخدمات',
      'tab_profile': 'حسابي',
      'sos_subtitle': 'اضغط مطولاً على الزر في حالات الطوارئ',
      'sos_hold': 'اضغط لـ 1.5 ثانية',
      'sos_sms': 'إرسال SMS بإحداثيات GPS (بدون إنترنت)',
      'night_on': 'إيقاف إضاءة وصفارة الليل',
      'night_off': 'وضع الإضاءة وصفارة الإنذار الليلي',
      'medical_card': 'البطاقة الطبية الرقمية',
      'ice_contact': 'رقم الطوارئ (ICE)',
      'language': 'لغة التطبيق',
      'dark_mode': 'الوضع الداكن',
      'admin_panel': 'لوحة الإدارة',
      'pharmacies': 'الصيدليات',
      'emergency_nums': 'أرقام الطوارئ',
      'missing_help': 'المفقودون والمساعدة',
      'first_aid': 'إسعافات أولية',
      'send_suggestion': 'إرسال اقتراح أو رقم خدمة',
      'check_update': 'التحقق من التحديثات',
      'about_app': 'حول التطبيق وشروط الاستخدام',
      'developed_by': 'تم التطوير بواسطة',
      'developer_name': 'Hamza Yasir Mohammed',
    },
    AppLanguage.english: {
      'app_title': 'Hawar Hatin - Akre',
      'tab_sos': 'SOS',
      'tab_blood': 'Blood',
      'tab_map': 'Map',
      'tab_services': 'Services',
      'tab_profile': 'Profile',
      'sos_subtitle': 'Hold the button during an emergency',
      'sos_hold': 'Hold for 1.5s',
      'sos_sms': 'Send Offline GPS SMS',
      'night_on': 'Stop Night Beacon & Siren',
      'night_off': 'Night Emergency Beacon & Siren',
      'medical_card': 'Digital Medical ID',
      'ice_contact': 'ICE Contact',
      'language': 'App Language',
      'dark_mode': 'Dark Mode',
      'admin_panel': 'Admin Panel',
      'pharmacies': 'Pharmacies',
      'emergency_nums': 'Emergency Numbers',
      'missing_help': 'Missing & Urgent Help',
      'first_aid': 'First Aid',
      'send_suggestion': 'Send Suggestion or Service Number',
      'check_update': 'Check for Updates',
      'about_app': 'About App & Terms',
      'developed_by': 'Developed by',
      'developer_name': 'Hamza Yasir Mohammed',
    },
  };
}