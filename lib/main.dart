import 'dart:async';
import 'dart:ui';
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

  unawaited(_initBackgroundServices());
}

Future<void> _initBackgroundServices() async {
  try {
    await NotificationService.instance.init();
    await FirebaseMessaging.instance.subscribeToTopic('blood_alerts_akre');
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

class _ResponsivePage extends StatelessWidget {
  final Widget child;
  final double maxWidth;

  const _ResponsivePage({required this.child, this.maxWidth = 760});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: SizedBox.expand(child: child),
      ),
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

  // نەخشە پڕ بە شاشە دەبێت؛ شاشەکانی تر لەسەر تابلێت/ئایپاد تا 760px فراوان و ڕێک دەبن
  final List<Widget> _screens = const [
    _ResponsivePage(child: SosScreen()),
    _ResponsivePage(child: BloodScreen()),
    AkreMapScreen(),
    _ResponsivePage(child: ServicesScreen()),
    _ResponsivePage(child: ProfileScreen()),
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
      (Icons.water_drop_rounded, app.t('tab_blood')),
      (Icons.map_rounded, app.t('tab_map')),
      (Icons.grid_view_rounded, app.t('tab_services')),
      (Icons.person_rounded, app.t('tab_profile')),
    ];

    return Scaffold(
      extendBody: true,
      appBar: AppBar(
        toolbarHeight: 62,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppTheme.primaryRed, AppTheme.darkRed],
                ),
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.primaryRed.withValues(alpha: 0.35),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: const Icon(
                Icons.health_and_safety_rounded,
                color: Colors.white,
                size: 19,
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    app.t('app_title'),
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_rounded,
                        size: 11,
                        color: AppTheme.accentBlue,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        'ئاکرێ • Akre',
                        style: TextStyle(
                          fontSize: 11,
                          color: isDark ? Colors.white54 : Colors.black54,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: const [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 8),
            child: AkreWeatherBanner(),
          ),
        ],
      ),
      body: Column(
        children: [
          const OfflineBanner(),
          const CityAlertBanner(),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 78),
              child: IndexedStack(
                index: _index,
                sizing: StackFit.expand,
                children: _screens,
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Align(
          alignment: Alignment.bottomCenter,
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(28),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppTheme.surfaceDark.withValues(alpha: 0.82)
                          : Colors.white.withValues(alpha: 0.90),
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.08)
                            : Colors.black.withValues(alpha: 0.08),
                        width: 1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(
                            alpha: isDark ? 0.45 : 0.12,
                          ),
                          blurRadius: 24,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: List.generate(navItems.length, (i) {
                        final selected = _index == i;
                        final item = navItems[i];
                        return GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => setState(() => _index = i),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 240),
                            curve: Curves.easeOutCubic,
                            padding: EdgeInsets.symmetric(
                              horizontal: selected ? 14 : 11,
                              vertical: 9,
                            ),
                            decoration: BoxDecoration(
                              color: selected
                                  ? AppTheme.primaryRed.withValues(alpha: 0.18)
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
                                      : (isDark
                                          ? Colors.white54
                                          : Colors.black54),
                                ),
                                if (selected) ...[
                                  const SizedBox(width: 6),
                                  Text(
                                    item.$2,
                                    style: const TextStyle(
                                      color: AppTheme.primaryRed,
                                      fontWeight: FontWeight.w700,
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
              ),
            ),
          ),
        ),
      ),
    );
  }
}