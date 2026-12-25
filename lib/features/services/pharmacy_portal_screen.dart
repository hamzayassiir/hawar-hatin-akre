import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/services/notification_service.dart';
import '../../core/services/push_sender_service.dart';
import '../../core/services/request_status_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/request_status_badge.dart';

String _trPh(AppController app, String key) {
  const texts = {
    AppLanguage.sorani: {
      'portal_title': 'پۆرتاڵی سەیدەلییەکان',
      'not_authorized':
          'ئەم هەژمارە ڕێگەپێدراو نییە بۆ پۆرتاڵی سەیدەلییەکان.\nتەنها ئەو هەژمارانەی لەلایەن ئەدمینەوە دروست کراون دەتوانن بچنە ژوورەوە.',
      'logout_switch': 'چوونەدەرەوە و چوونەژوورەوە بە هەژماری سەیدەلیە',
      'login_title': 'چوونەژوورەوەی سەیدەلییەکان',
      'login_header': 'چوونەژوورەوەی تایبەت بە سەیدەلییەکانی ئاکرێ',
      'login_sub': 'هەژمار تەنها لەلایەن ئەدمینەوە دروست دەکرێت',
      'email_label': 'ئیمەیڵی سەیدەلیە',
      'pass_label': 'وشەی نهێنی',
      'login_btn': 'چوونەژوورەوە',
      'not_registered_err':
          'ئەم ئیمەیڵە وەک سەیدەلیە تۆمار نەکراوە؛ تکایە پەیوەندی بە ئەدمینەوە بکە.',
      'wrong_cred_err': 'ئیمەیڵ یان وشەی نهێنی هەڵەیە',
      'conn_err': 'کێشەیەک لە پەیوەندی ڕوویدا؛ دووبارە هەوڵ بدەرەوە.',
      'dash_title': 'داواکاریی دەرمان (سەیدەلیە)',
      'logout_tip': 'چوونەدەرەوە',
      'setup_profile': 'ڕێکخستنی زانیاری و لۆکەیشنی سەیدەلییەکەت',
      'pharmacy_prefix': 'سەیدەلیەی',
      'gps_saved': 'GPS تۆمارکراوە ✓',
      'gps_missing': 'تکایە لۆکەیشنی GPS تۆمار بکە',
      'name_label': 'ناوی سەیدەلیە',
      'phone_label': 'ژمارەی مۆبایلی سەیدەلیە',
      'address_label': 'ناونیشانی ورد',
      'get_gps': 'وەرگرتنی GPS',
      'wait_gps': 'چاوەڕوان بە...',
      'test_gps': 'پشکنینی لۆکەیشن لە نەخشە',
      'save_btn': 'پاشەکەوتکردن',
      'profile_saved': 'زانیاری و لۆکەیشنی سەیدەلییەکە پاشەکەوت کرا ✓',
      'gps_off_err': 'تکایە خزمەتگوزاریی GPSی مۆبایلەکەت داگیرسێنە.',
      'gps_perm_err': 'تکایە ڕێگەپێدانی شوێن (Location) چالاک بکە.',
      'gps_fail_err': 'نەتوانرا شوێنی GPS وەربگیرێت؛ دڵنیابە GPS کراوەیە.',
      'need_name_phone':
          'تکایە سەرەتا لە سەرەوە ناو و ژمارەی مۆبایلی سەیدەلییەکەت بنووسە.',
      'accept_dialog_title': 'قبووڵکردن و ناردنی زانیاری و لۆکەیشن',
      'price_label': 'نرخ (بۆ نموونە: ٥,٠٠٠ دینار)',
      'note_label': 'تێبینی (بۆ نموونە: ئەڵمانییەکەی هەیە)',
      'accept_dialog_info':
          'ناو، ژمارەی مۆبایل و لۆکەیشنی GPSی سەیدەلییەکەت ڕاستەوخۆ بۆ داواکار دەنێردرێت و داواکارییەکە قفڵ دەبێت.',
      'cancel_btn': 'پاشگەزبوونەوە',
      'accept_send_btn': 'قبووڵکردن و ناردن',
      'accepted_ok': 'داواکارییەکە قبووڵ کرا و زانیاری و لۆکەیشن نێردرا ✓',
      'already_taken':
          'ئەم داواکارییە پێشتر لەلایەن سەیدەلییەکی ترەوە قبووڵ کراوە!',
      'no_requests': 'لە ئێستادا هیچ داواکارییەکی دەرمان نییە.',
      'med_label': 'دەرمان',
      'notes_label': 'تێبینی',
      'area_label': 'ناوچە',
      'taken_by': 'وەرگیراوە لەلایەن',
      'have_and_accept': 'لام هەیە و قبووڵی دەکەم (ناردنی ژمارە و لۆکەیشن)',
    },
    AppLanguage.badini: {
      'portal_title': 'پۆرتالا دەرمانخانان',
      'not_authorized':
          'ئەڤ هەژمارە ڕێپێدای نینە بۆ پۆرتالا دەرمانخانان.\nتەنێ ئەو هەژمارێن ژ لایێ ئەدمینی ڤە هاتینە دروستکرن دشێن بچنە ژوور.',
      'logout_switch': 'دەرکەفتن و چوونەژوور ب هەژمارا دەرمانخانێ',
      'login_title': 'چوونەژووربوونا دەرمانخانان',
      'login_header': 'چوونەژووربوونا تایبەت ب دەرمانخانێن ئاکرێ',
      'login_sub': 'هەژمار تەنێ ژ لایێ ئەدمینی ڤە دهێتە دروستکرن',
      'email_label': 'ئیمەیڵێ دەرمانخانێ',
      'pass_label': 'پەیڤا نهێنی',
      'login_btn': 'چوونەژوور',
      'not_registered_err':
          'ئەڤ ئیمەیڵە وەک دەرمانخانە نەهاتیە تۆمارکرن؛ هیڤیە پەیوەندیێ ب ئەدمینی بکە.',
      'wrong_cred_err': 'ئیمەیڵ یان پەیڤا نهێنی شاشە',
      'conn_err': 'ئاریشەیەک د پەیوەندیێ دا چێبوو؛ دووبارە هەول بدە.',
      'dash_title': 'داخوازیێن دەرمانان (دەرمانخانە)',
      'logout_tip': 'دەرکەفتن',
      'setup_profile': 'ڕێکخستنا پێزانین و لۆکەیشنا دەرمانخانا تە',
      'pharmacy_prefix': 'دەرمانخانا',
      'gps_saved': 'GPS هاتیە تۆمارکرن ✓',
      'gps_missing': 'هیڤیە لۆکەیشنا GPS تۆمار بکە',
      'name_label': 'ناڤێ دەرمانخانێ',
      'phone_label': 'ژمارا مۆبایلا دەرمانخانێ',
      'address_label': 'ناڤنیشانێ هویر',
      'get_gps': 'وەرگرتنا GPS',
      'wait_gps': 'چاڤەڕێ بە...',
      'test_gps': 'پشکنینا لۆکەیشنێ ل سەر نەخشێ',
      'save_btn': 'پاشەکەوتکرن',
      'profile_saved': 'پێزانین و لۆکەیشنا دەرمانخانێ هاتنە پاشەکەوتکرن ✓',
      'gps_off_err': 'هیڤیە خزمەتگوزاریا GPS یا مۆبایلا خۆ هەلکە.',
      'gps_perm_err': 'هیڤیە ڕێپێدانا جهی (Location) چالاک بکە.',
      'gps_fail_err': 'نەشیا جهێ GPS وەرگریت؛ پشتڕاست بە GPS یا ڤەکریە.',
      'need_name_phone':
          'هیڤیە بەری هەر تشتی ل سەری ناڤ و ژمارا مۆبایلا دەرمانخانا خۆ بنڤیسە.',
      'accept_dialog_title': 'قەبیلکرن و هنارتنا پێزانین و لۆکەیشنێ',
      'price_label': 'بها (بۆ نموونە: ٥,٠٠٠ دینار)',
      'note_label': 'تێبینی (بۆ نموونە: یا ئەڵمانی هەیە)',
      'accept_dialog_info':
          'ناڤ، ژمارا مۆبایلێ و لۆکەیشنا GPS یا دەرمانخانا تە ڕاستەوخۆ بۆ داخوازیار دهێتە هنارتن و داخوازی دهێتە قفڵکرن.',
      'cancel_btn': 'پاشگەزبوون',
      'accept_send_btn': 'قەبیلکرن و هنارتن',
      'accepted_ok': 'داخوازی هاتە قەبیلکرن و پێزانین و لۆکەیشن هاتنە هنارتن ✓',
      'already_taken':
          'ئەڤ داخوازیە بەری نوکە ژ لایێ دەرمانخانەکا دی ڤە هاتیە قەبیلکرن!',
      'no_requests': 'نوکە چ داخوازیێن دەرمانی نینن.',
      'med_label': 'دەرمان',
      'notes_label': 'تێبینی',
      'area_label': 'دەڤەر',
      'taken_by': 'هاتیە وەرگرتن ژ لایێ',
      'have_and_accept': 'ل دەف من هەیە و قەبیل دکەم (هنارتنا ژمارە و لۆکەیشنێ)',
    },
    AppLanguage.arabic: {
      'portal_title': 'بوابة الصيدليات',
      'not_authorized':
          'هذا الحساب غير مخوّل لبوابة الصيدليات.\nفقط الحسابات المُنشأة من قِبل الإدارة يمكنها تسجيل الدخول.',
      'logout_switch': 'تسجيل الخروج والدخول بحساب الصيدلية',
      'login_title': 'دخول الصيدليات',
      'login_header': 'تسجيل الدخول الخاص بصيدليات عقرة',
      'login_sub': 'يتم إنشاء الحسابات من قِبل الإدارة فقط',
      'email_label': 'بريد الصيدلية الإلكتروني',
      'pass_label': 'كلمة المرور',
      'login_btn': 'تسجيل الدخول',
      'not_registered_err':
          'هذا البريد غير مسجل كصيدلية؛ يرجى التواصل مع الإدارة.',
      'wrong_cred_err': 'البريد الإلكتروني أو كلمة المرور غير صحيحة',
      'conn_err': 'حدث خطأ في الاتصال؛ يرجى المحاولة مجدداً.',
      'dash_title': 'طلبات الأدوية (الصيدلية)',
      'logout_tip': 'تسجيل الخروج',
      'setup_profile': 'إعداد معلومات وموقع الصيدلية',
      'pharmacy_prefix': 'صيدلية',
      'gps_saved': 'تم حفظ موقع GPS ✓',
      'gps_missing': 'يرجى تحديد موقع GPS الخاص بالصيدلية',
      'name_label': 'اسم الصيدلية',
      'phone_label': 'رقم هاتف الصيدلية',
      'address_label': 'العنوان التفصيلي',
      'get_gps': 'تحديد موقع GPS',
      'wait_gps': 'يرجى الانتظار...',
      'test_gps': 'معاينة الموقع على الخريطة',
      'save_btn': 'حفظ',
      'profile_saved': 'تم حفظ معلومات وموقع الصيدلية ✓',
      'gps_off_err': 'يرجى تفعيل خدمة الموقع (GPS) في هاتفك.',
      'gps_perm_err': 'يرجى منح صلاحية الوصول إلى الموقع.',
      'gps_fail_err': 'تعذر الحصول على الموقع؛ تأكد من تفعيل GPS.',
      'need_name_phone':
          'يرجى إدخال اسم الصيدلية ورقم الهاتف في الأعلى أولاً.',
      'accept_dialog_title': 'قبول الطلب وإرسال الموقع والرقم',
      'price_label': 'السعر (مثال: 5,000 دينار)',
      'note_label': 'ملاحظة (مثال: متوفر ألماني)',
      'accept_dialog_info':
          'سيتم إرسال اسم ورقم وموقع GPS الصيدلية مباشرة لصاحب الطلب وقفل الطلب باسمك.',
      'cancel_btn': 'إلغاء',
      'accept_send_btn': 'قبول وإرسال',
      'accepted_ok': 'تم قبول الطلب وإرسال الرقم والموقع للعميل ✓',
      'already_taken': 'تم قبول هذا الطلب مسبقاً من صيدلية أخرى!',
      'no_requests': 'لا توجد طلبات أدوية حالياً.',
      'med_label': 'الدواء',
      'notes_label': 'ملاحظات',
      'area_label': 'المنطقة',
      'taken_by': 'تم القبول بواسطة',
      'have_and_accept': 'متوفر لدي وأقبل الطلب (إرسال الرقم والموقع)',
    },
    AppLanguage.english: {
      'portal_title': 'Pharmacy Portal',
      'not_authorized':
          'This account is not authorized for the Pharmacy Portal.\nOnly accounts created by the admin can sign in.',
      'logout_switch': 'Sign out and switch to a pharmacy account',
      'login_title': 'Pharmacy Sign In',
      'login_header': 'Akre Pharmacies Portal',
      'login_sub': 'Accounts are created by the admin only',
      'email_label': 'Pharmacy Email',
      'pass_label': 'Password',
      'login_btn': 'Sign In',
      'not_registered_err':
          'This email is not registered as a pharmacy; please contact admin.',
      'wrong_cred_err': 'Incorrect email or password',
      'conn_err': 'Connection error; please try again.',
      'dash_title': 'Medicine Requests (Pharmacy)',
      'logout_tip': 'Sign Out',
      'setup_profile': 'Set up your pharmacy details & GPS location',
      'pharmacy_prefix': 'Pharmacy',
      'gps_saved': 'GPS saved ✓',
      'gps_missing': 'Please save your pharmacy GPS location',
      'name_label': 'Pharmacy Name',
      'phone_label': 'Pharmacy Phone Number',
      'address_label': 'Exact Address',
      'get_gps': 'Capture GPS',
      'wait_gps': 'Please wait...',
      'test_gps': 'Preview pin on map',
      'save_btn': 'Save',
      'profile_saved': 'Pharmacy details and GPS saved ✓',
      'gps_off_err': 'Please enable GPS location services on your phone.',
      'gps_perm_err': 'Please grant location permission.',
      'gps_fail_err': 'Could not fetch GPS; make sure location is enabled.',
      'need_name_phone':
          'Please enter your pharmacy name and phone number above first.',
      'accept_dialog_title': 'Accept & Send Phone + Location',
      'price_label': 'Price (e.g. 5,000 IQD)',
      'note_label': 'Note (e.g. German brand available)',
      'accept_dialog_info':
          'Your pharmacy name, phone number, and GPS location will be sent directly to the requester.',
      'cancel_btn': 'Cancel',
      'accept_send_btn': 'Accept & Send',
      'accepted_ok': 'Request accepted and pharmacy details sent ✓',
      'already_taken': 'This request was already accepted by another pharmacy!',
      'no_requests': 'No medicine requests right now.',
      'med_label': 'Medicine',
      'notes_label': 'Notes',
      'area_label': 'Area',
      'taken_by': 'Accepted by',
      'have_and_accept': 'Available — Accept (Send Phone & Location)',
    },
  };
  return texts[app.language]?[key] ?? texts[AppLanguage.sorani]![key]!;
}

class PharmacyPortalScreen extends StatelessWidget {
  const PharmacyPortalScreen({super.key});

  Future<bool> _isAuthorizedPharmacy(String uid) async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('pharmacy_accounts')
          .doc(uid)
          .get()
          .timeout(const Duration(seconds: 10));
      return doc.exists;
    } catch (_) {
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();

    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Scaffold(
            backgroundColor: AppTheme.bg(context),
            body: const Center(child: CircularProgressIndicator()),
          );
        }
        final user = snapshot.data;
        if (user == null) return const _PharmacyLoginView();

        return FutureBuilder<bool>(
          future: _isAuthorizedPharmacy(user.uid),
          builder: (context, roleSnap) {
            if (roleSnap.connectionState == ConnectionState.waiting) {
              return Scaffold(
                backgroundColor: AppTheme.bg(context),
                body: const Center(child: CircularProgressIndicator()),
              );
            }
            if (roleSnap.data != true) {
              return Scaffold(
                backgroundColor: AppTheme.bg(context),
                appBar: AppBar(title: Text(_trPh(app, 'portal_title'))),
                body: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.lock_rounded,
                          size: 64,
                          color: AppTheme.primaryRed,
                        ),
                        const SizedBox(height: 14),
                        Text(
                          _trPh(app, 'not_authorized'),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 15,
                            height: 1.5,
                            color: AppTheme.textPrimary(context),
                          ),
                        ),
                        const SizedBox(height: 18),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.primaryRed,
                            foregroundColor: Colors.white,
                          ),
                          onPressed: () async {
                            await NotificationService.instance
                                .setPharmacySubscription(false)
                                .catchError((_) {});
                            await FirebaseAuth.instance.signOut();
                          },
                          icon: const Icon(Icons.logout_rounded),
                          label: Text(_trPh(app, 'logout_switch')),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }
            return _PharmacyDashboardView(user: user);
          },
        );
      },
    );
  }
}

class _PharmacyLoginView extends StatefulWidget {
  const _PharmacyLoginView();

  @override
  State<_PharmacyLoginView> createState() => _PharmacyLoginViewState();
}

class _PharmacyLoginViewState extends State<_PharmacyLoginView> {
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _login(AppController app) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final cred = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: _emailCtrl.text.trim(),
        password: _passCtrl.text.trim(),
      );
      final uid = cred.user?.uid;
      if (uid != null) {
        final doc = await FirebaseFirestore.instance
            .collection('pharmacy_accounts')
            .doc(uid)
            .get()
            .timeout(const Duration(seconds: 10));
        if (!doc.exists) {
          await FirebaseAuth.instance.signOut();
          if (mounted) {
            setState(() => _error = _trPh(app, 'not_registered_err'));
          }
          return;
        }
      }
      await NotificationService.instance
          .setPharmacySubscription(true)
          .catchError((_) {});
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        setState(() => _error = '${_trPh(app, 'wrong_cred_err')} (${e.code})');
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = _trPh(app, 'conn_err'));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();

    return Scaffold(
      backgroundColor: AppTheme.bg(context),
      appBar: AppBar(title: Text(_trPh(app, 'login_title'))),
      body: Center(
        child: SingleChildScrollView(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: AppTheme.surface(context),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: AppTheme.border(context)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Icon(
                      Icons.local_pharmacy_rounded,
                      size: 58,
                      color: AppTheme.accentGreen,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _trPh(app, 'login_header'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textPrimary(context),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _trPh(app, 'login_sub'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary(context),
                      ),
                    ),
                    const SizedBox(height: 20),
                    TextField(
                      controller: _emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      decoration: InputDecoration(
                        labelText: _trPh(app, 'email_label'),
                        prefixIcon: const Icon(Icons.email_rounded),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _passCtrl,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: _trPh(app, 'pass_label'),
                        prefixIcon: const Icon(Icons.lock_rounded),
                      ),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        _error!,
                        style: const TextStyle(
                          color: AppTheme.primaryRed,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.accentGreen,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: _loading ? null : () => _login(app),
                      child: _loading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : Text(_trPh(app, 'login_btn')),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PharmacyDashboardView extends StatefulWidget {
  final User user;
  const _PharmacyDashboardView({required this.user});

  @override
  State<_PharmacyDashboardView> createState() => _PharmacyDashboardViewState();
}

class _PharmacyDashboardViewState extends State<_PharmacyDashboardView> {
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  double? _lat;
  double? _lng;
  bool _gettingLoc = false;
  bool _loadingProfile = true;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    unawaited(
      NotificationService.instance
          .setPharmacySubscription(true)
          .catchError((_) {}),
    );

    try {
      final doc = await FirebaseFirestore.instance
          .collection('pharmacy_accounts')
          .doc(widget.user.uid)
          .get()
          .timeout(const Duration(seconds: 10));
      if (doc.exists && mounted) {
        final data = doc.data()!;
        setState(() {
          _nameCtrl.text = '${data['name'] ?? ''}';
          _phoneCtrl.text = '${data['phone'] ?? ''}';
          _addressCtrl.text = '${data['address'] ?? ''}';
          _lat = (data['lat'] as num?)?.toDouble();
          _lng = (data['lng'] as num?)?.toDouble();
        });
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loadingProfile = false);
    }
  }

  Future<void> _saveProfile({bool showMessage = true}) async {
    final app = context.read<AppController>();
    await FirebaseFirestore.instance
        .collection('pharmacy_accounts')
        .doc(widget.user.uid)
        .set({
      'email': widget.user.email ?? '',
      'role': 'pharmacy',
      'name': _nameCtrl.text.trim(),
      'phone': _phoneCtrl.text.trim(),
      'address': _addressCtrl.text.trim(),
      'lat': _lat,
      'lng': _lng,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    if (showMessage && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_trPh(app, 'profile_saved')),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<bool> _captureGps({bool silent = false}) async {
    final app = context.read<AppController>();
    setState(() => _gettingLoc = true);
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(_trPh(app, 'gps_off_err')),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
        return false;
      }

      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(_trPh(app, 'gps_perm_err')),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
        return false;
      }

      final pos = await Geolocator.getCurrentPosition();
      if (mounted) {
        setState(() {
          _lat = pos.latitude;
          _lng = pos.longitude;
        });
      }
      await _saveProfile(showMessage: !silent);
      return true;
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_trPh(app, 'gps_fail_err')),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return false;
    } finally {
      if (mounted) setState(() => _gettingLoc = false);
    }
  }

  Future<void> _previewSavedGps() async {
    if (_lat == null || _lng == null) return;
    final uri = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=$_lat,$_lng',
    );
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _acceptRequest(DocumentSnapshot doc, AppController app) async {
    final pharmacyName = _nameCtrl.text.trim();
    final pharmacyPhone = _phoneCtrl.text.trim();

    if (pharmacyName.isEmpty || pharmacyPhone.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_trPh(app, 'need_name_phone')),
          backgroundColor: Colors.orange.shade800,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    if (_lat == null || _lng == null) {
      final gotLocation = await _captureGps(silent: true);
      if (!gotLocation || _lat == null || _lng == null) return;
    } else {
      await _saveProfile(showMessage: false);
    }

    if (!mounted) return;

    final priceCtrl = TextEditingController();
    final noteCtrl = TextEditingController();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface(ctx),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Text(
          _trPh(app, 'accept_dialog_title'),
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 16,
            color: AppTheme.textPrimary(ctx),
          ),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.accentGreen.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppTheme.accentGreen.withValues(alpha: 0.35),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${_trPh(app, 'pharmacy_prefix')}: $pharmacyName',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 12.5,
                        color: AppTheme.textPrimary(ctx),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      pharmacyPhone,
                      textDirection: TextDirection.ltr,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                        color: AppTheme.accentGreen,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: priceCtrl,
                decoration: InputDecoration(
                  labelText: _trPh(app, 'price_label'),
                  prefixIcon: const Icon(Icons.payments_rounded),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: noteCtrl,
                decoration: InputDecoration(
                  labelText: _trPh(app, 'note_label'),
                  prefixIcon: const Icon(Icons.notes_rounded),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(
                    Icons.location_on_rounded,
                    size: 16,
                    color: AppTheme.accentGreen,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      _trPh(app, 'accept_dialog_info'),
                      style: TextStyle(
                        fontSize: 11.5,
                        color: AppTheme.textSecondary(ctx),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(_trPh(app, 'cancel_btn')),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.accentGreen,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(_trPh(app, 'accept_send_btn')),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    final mapsUrl =
        'https://www.google.com/maps/dir/?api=1&destination=$_lat,$_lng&travelmode=driving';

    String requesterToken = '';

    final accepted =
        await FirebaseFirestore.instance.runTransaction<bool>((tx) async {
      final fresh = await tx.get(doc.reference);
      final freshData = fresh.data() as Map<String, dynamic>?;
      final currentStatus = '${freshData?['status'] ?? 'pending'}';
      if (currentStatus == 'accepted' || currentStatus == 'completed') {
        return false;
      }

      requesterToken = '${freshData?['requesterFcmToken'] ?? ''}';

      tx.update(doc.reference, {
        'status': 'accepted',
        'acceptedByUid': widget.user.uid,
        'acceptedByPharmacy': pharmacyName,
        'acceptedByName': pharmacyName,
        'acceptedByPhone': pharmacyPhone,
        'pharmacyPhone': pharmacyPhone,
        'pharmacyAddress': _addressCtrl.text.trim(),
        'pharmacyPrice': priceCtrl.text.trim(),
        'pharmacyNote': noteCtrl.text.trim(),
        'pharmacyLat': _lat,
        'pharmacyLng': _lng,
        'pharmacyMapUrl': mapsUrl,
        'pharmacyMapsUrl': mapsUrl,
        'acceptedAt': FieldValue.serverTimestamp(),
      });
      return true;
    });

    if (accepted && requesterToken.trim().isNotEmpty) {
      unawaited(
        PushSenderService.sendAcceptedAlertToRequester(
          requesterFcmToken: requesterToken,
          title: '✅ داواکاریی دەرمانەکەت وەرگیرا!',
          message: 'سەیدەلیەی $pharmacyName قبووڵی کرد • مۆبایل: $pharmacyPhone',
        ),
      );
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            accepted
                ? _trPh(app, 'accepted_ok')
                : _trPh(app, 'already_taken'),
          ),
          backgroundColor: accepted ? AppTheme.accentGreen : Colors.orange,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();

    if (_loadingProfile) {
      return Scaffold(
        backgroundColor: AppTheme.bg(context),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: AppTheme.bg(context),
      appBar: AppBar(
        title: Text(_trPh(app, 'dash_title')),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout_rounded),
            tooltip: _trPh(app, 'logout_tip'),
            onPressed: () async {
              await NotificationService.instance
                  .setPharmacySubscription(false)
                  .catchError((_) {});
              await FirebaseAuth.instance.signOut();
            },
          ),
        ],
      ),
      body: Column(
        children: [
          ExpansionTile(
            initiallyExpanded: _nameCtrl.text.isEmpty ||
                _phoneCtrl.text.isEmpty ||
                _lat == null,
            leading:
                const Icon(Icons.store_rounded, color: AppTheme.accentGreen),
            title: Text(
              _nameCtrl.text.isEmpty
                  ? _trPh(app, 'setup_profile')
                  : '${_trPh(app, 'pharmacy_prefix')}: ${_nameCtrl.text}',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimary(context),
              ),
            ),
            subtitle: Text(
              _lat != null
                  ? '${widget.user.email ?? ''} • ${_trPh(app, 'gps_saved')}'
                  : _trPh(app, 'gps_missing'),
              style: TextStyle(
                color: _lat != null
                    ? AppTheme.accentGreen
                    : AppTheme.textSecondary(context),
                fontSize: 12,
              ),
            ),
            childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            children: [
              TextField(
                controller: _nameCtrl,
                decoration: InputDecoration(
                  labelText: _trPh(app, 'name_label'),
                  prefixIcon: const Icon(Icons.local_pharmacy_rounded),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  labelText: _trPh(app, 'phone_label'),
                  prefixIcon: const Icon(Icons.phone_rounded),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _addressCtrl,
                decoration: InputDecoration(
                  labelText: _trPh(app, 'address_label'),
                  prefixIcon: const Icon(Icons.place_rounded),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _gettingLoc ? null : () => _captureGps(),
                      icon: const Icon(Icons.my_location_rounded, size: 18),
                      label: Text(
                        _gettingLoc
                            ? _trPh(app, 'wait_gps')
                            : _trPh(app, 'get_gps'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.accentGreen,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () => _saveProfile(),
                      child: Text(_trPh(app, 'save_btn')),
                    ),
                  ),
                ],
              ),
              if (_lat != null && _lng != null) ...[
                const SizedBox(height: 6),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    onPressed: _previewSavedGps,
                    icon: const Icon(Icons.map_rounded, size: 16),
                    label: Text(_trPh(app, 'test_gps')),
                  ),
                ),
              ],
            ],
          ),
          Divider(height: 1, color: AppTheme.border(context)),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('medicine_requests')
                  .orderBy('createdAt', descending: true)
                  .limit(40)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final docs = snapshot.data?.docs ?? [];
                if (docs.isEmpty) {
                  return Center(
                    child: Text(
                      _trPh(app, 'no_requests'),
                      style: TextStyle(color: AppTheme.textSecondary(context)),
                    ),
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final doc = docs[index];
                    final data = doc.data() as Map<String, dynamic>;
                    final imgB64 = data['imageBase64'] as String?;
                    final status = '${data['status'] ?? 'pending'}';
                    final acceptedByUid = data['acceptedByUid'] as String?;
                    final acceptedByPharmacy =
                        '${data['acceptedByPharmacy'] ?? data['acceptedByName'] ?? ''}';
                    final isMine = acceptedByUid == widget.user.uid;
                    final isLocked =
                        status == 'accepted' || status == 'completed';

                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppTheme.surface(context),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: status == 'completed'
                              ? AppTheme.accentGreen.withValues(alpha: 0.45)
                              : status == 'accepted'
                                  ? AppTheme.accentBlue.withValues(alpha: 0.45)
                                  : AppTheme.border(context),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Flexible(
                                child: RequestStatusBadge(
                                  status: status,
                                  acceptedByName: acceptedByPharmacy.isNotEmpty
                                      ? acceptedByPharmacy
                                      : null,
                                ),
                              ),
                              if (status == 'accepted' && isMine)
                                TextButton.icon(
                                  style: TextButton.styleFrom(
                                    foregroundColor: AppTheme.accentGreen,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                    ),
                                    minimumSize: Size.zero,
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  onPressed: () =>
                                      RequestStatusService.markCompleted(
                                    collection: 'medicine_requests',
                                    docId: doc.id,
                                  ),
                                  icon: const Icon(
                                    Icons.check_circle_rounded,
                                    size: 16,
                                  ),
                                  label: Text(
                                    app.t('status_completed'),
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          RequestProgressSteps(status: status),
                          const SizedBox(height: 12),
                          if (imgB64 != null && imgB64.isNotEmpty) ...[
                            ClipRRect(
                              borderRadius: BorderRadius.circular(14),
                              child: Image.memory(
                                base64Decode(imgB64),
                                height: 170,
                                fit: BoxFit.cover,
                              ),
                            ),
                            const SizedBox(height: 10),
                          ],
                          Text(
                            '${_trPh(app, 'med_label')}: ${data['medicineName'] ?? ''}',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: AppTheme.textPrimary(context),
                            ),
                          ),
                          if ('${data['notes'] ?? ''}'.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(
                                '${_trPh(app, 'notes_label')}: ${data['notes']}',
                                style: TextStyle(
                                  color: AppTheme.textSecondary(context),
                                ),
                              ),
                            ),
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              '${_trPh(app, 'area_label')}: ${data['area'] ?? ''}',
                              style: TextStyle(
                                color: AppTheme.textSecondary(context),
                                fontSize: 12.5,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: isLocked
                                  ? Colors.blueGrey.shade700
                                  : AppTheme.accentGreen,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                            onPressed: isLocked
                                ? null
                                : () => _acceptRequest(doc, app),
                            icon: Icon(
                              isLocked
                                  ? Icons.lock_rounded
                                  : Icons.check_rounded,
                              size: 18,
                            ),
                            label: Text(
                              status == 'completed'
                                  ? app.t('status_completed_check')
                                  : isLocked
                                      ? '${_trPh(app, 'taken_by')} $acceptedByPharmacy'
                                      : _trPh(app, 'have_and_accept'),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}