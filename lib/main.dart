import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/localization/app_localizations.dart';
import 'core/services/notification_service.dart';
import 'core/services/realtime_alert_listener.dart';
import 'core/services/update_service.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/akre_weather_banner.dart';
import 'core/widgets/city_alert_banner.dart';
import 'core/widgets/offline_banner.dart';
import 'features/blood/blood_screen.dart';
import 'features/map/akre_map_screen.dart';
import 'features/onboarding/onboarding_screen.dart';
import 'features/onboarding/splash_screen.dart';
import 'features/profile/profile_screen.dart';
import 'features/services/services_screen.dart';
import 'features/sos/sos_screen.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    FirebaseFirestore.instance.settings = const Settings(
      persistenceEnabled: true,
      cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
    );
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  } catch (e) {
    debugPrint('Firebase init error: $e');
  }

  runApp(
    ChangeNotifierProvider(
      create: (_) => AppController(),
      child: const HawarhatinAkreApp(),
    ),
  );

  // کارپێکردنی نۆتیفیکەیشنەکان لە باکگراوند تا شاشەی ئایفۆن نەوەستێنن
  unawaited(_initBackgroundServices());
}

Future<void> _initBackgroundServices() async {
  try {
    await NotificationService.instance.init();
  } catch (e) {
    debugPrint('Notification init error: $e');
  }
  try {
    await RealtimeAlertListener.instance.start();
  } catch (e) {
    debugPrint('Realtime alert error: $e');
  }
}

class HawarhatinAkreApp extends StatelessWidget {
  const HawarhatinAkreApp({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'هاوار هاتن - ئاکرێ',
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: app.isDark ? ThemeMode.dark : ThemeMode.light,
      builder: (context, child) {
        return Directionality(
          textDirection: app.isRtl ? TextDirection.rtl : TextDirection.ltr,
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: const SplashScreen(nextScreen: MainShellScreen()),
    );
  }
}

class MainShellScreen extends StatefulWidget {
  const MainShellScreen({super.key});

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen> {
  int _index = 0;
  bool _showOnboarding = false;

  final List<Widget> _screens = const [
    SosScreen(),
    BloodScreen(),
    AkreMapScreen(),
    ServicesScreen(),
    ProfileScreen(),
  ];

  @override
  void initState() {
    super.initState();
    _checkOnboarding();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) UpdateService.checkForUpdate(context);
    });
  }

  Future<void> _checkOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    final seen = prefs.getBool('seen_onboarding') ?? false;
    if (!seen && mounted) {
      setState(() => _showOnboarding = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (_showOnboarding) {
      return OnboardingScreen(
        onFinished: () => setState(() => _showOnboarding = false),
      );
    }

    final navItems = [
      (Icons.sos_rounded, app.t('tab_sos')),
      (Icons.bloodtype_rounded, app.t('tab_blood')),
      (Icons.map_rounded, app.t('tab_map')),
      (Icons.grid_view_rounded, app.t('tab_services')),
      (Icons.person_rounded, app.t('tab_profile')),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppTheme.primaryRed.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.health_and_safety_rounded,
                color: AppTheme.primaryRed,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                app.t('app_title'),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: const [AkreWeatherBanner()],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Column(
            children: [
              const OfflineBanner(),
              const CityAlertBanner(),
              Expanded(
                child: IndexedStack(index: _index, children: _screens),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          margin: const EdgeInsets.fromLTRB(14, 0, 14, 12),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E293B) : Colors.white,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(
              color: isDark
                  ? const Color(0xFF334155)
                  : const Color(0xFFE2E8F0),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.08),
                blurRadius: 20,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(navItems.length, (i) {
              final selected = _index == i;
              final item = navItems[i];
              return GestureDetector(
                onTap: () => setState(() => _index = i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  padding: EdgeInsets.symmetric(
                    horizontal: selected ? 14 : 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? AppTheme.primaryRed.withValues(alpha: 0.14)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        item.$1,
                        size: 22,
                        color: selected
                            ? AppTheme.primaryRed
                            : (isDark ? Colors.white60 : Colors.grey.shade600),
                      ),
                      if (selected) ...[
                        const SizedBox(width: 6),
                        Text(
                          item.$2,
                          style: const TextStyle(
                            color: AppTheme.primaryRed,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}