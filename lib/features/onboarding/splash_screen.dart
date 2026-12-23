import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/theme/app_theme.dart';

class SplashScreen extends StatefulWidget {
  final Widget nextScreen;
  const SplashScreen({super.key, required this.nextScreen});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _introCtrl;
  late final AnimationController _pulseCtrl;
  late final AnimationController _progressCtrl;

  late final Animation<double> _fadeAnim;
  late final Animation<double> _scaleAnim;
  late final Animation<Offset> _slideAnim;

  Timer? _navTimer;

  @override
  void initState() {
    super.initState();

    _introCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );

    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat();

    _progressCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2150),
    )..forward();

    _fadeAnim = CurvedAnimation(
      parent: _introCtrl,
      curve: Curves.easeOutCubic,
    );

    _scaleAnim = Tween<double>(begin: 0.78, end: 1.0).animate(
      CurvedAnimation(parent: _introCtrl, curve: Curves.easeOutBack),
    );

    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.14),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _introCtrl, curve: Curves.easeOutCubic),
    );

    _introCtrl.forward();

    _navTimer = Timer(const Duration(milliseconds: 2250), () {
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 450),
          pageBuilder: (_, _, _) => widget.nextScreen,
          transitionsBuilder: (_, animation, _, child) => FadeTransition(
            opacity: CurvedAnimation(
              parent: animation,
              curve: Curves.easeOut,
            ),
            child: child,
          ),
        ),
      );
    });
  }

  @override
  void dispose() {
    _navTimer?.cancel();
    _introCtrl.dispose();
    _pulseCtrl.dispose();
    _progressCtrl.dispose();
    super.dispose();
  }

  String _subtitle(AppLanguage lang) {
    return switch (lang) {
      AppLanguage.sorani => 'فریاکەوتن و خزمەتگوزاریی تەندروستیی خێرا',
      AppLanguage.badini => 'هاوارهاتن و خزمەتگوزاریێن ساخلەمیێ یێن بلەز',
      AppLanguage.arabic => 'الطوارئ والخدمات الصحية السريعة',
      AppLanguage.english => 'Fast Emergency & Health Services',
    };
  }

  String _cityTag(AppLanguage lang) {
    return switch (lang) {
      AppLanguage.arabic => 'عقرة • 24/7',
      AppLanguage.english => 'Akre, Kurdistan • 24/7',
      _ => 'ئاکرێ • 24/7',
    };
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final isDark = AppTheme.isDark(context);

    return Scaffold(
      backgroundColor: AppTheme.bg(context),
      body: SizedBox.expand(
        child: Stack(
          fit: StackFit.expand,
          children: [
            // باکگراوندی نەرمی مۆدێرن بە تەواوی شاشەکە
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isDark
                        ? const [
                            Color(0xFF070B14),
                            Color(0xFF0D1424),
                            Color(0xFF090E1A),
                          ]
                        : const [
                            Color(0xFFF8FAFC),
                            Color(0xFFF1F5F9),
                            Color(0xFFFFFFFF),
                          ],
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                  ),
                ),
              ),
            ),

            // تیشکی نەرمی سوور لە سەرەوە
            Positioned(
              top: -110,
              right: -90,
              child: Container(
                width: 300,
                height: 300,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      AppTheme.primaryRed.withValues(
                        alpha: isDark ? 0.24 : 0.14,
                      ),
                      AppTheme.primaryRed.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),

            // تیشکی نەرمی شین لە خوارەوە
            Positioned(
              bottom: -120,
              left: -90,
              child: Container(
                width: 320,
                height: 320,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      AppTheme.accentBlue.withValues(
                        alpha: isDark ? 0.20 : 0.12,
                      ),
                      AppTheme.accentBlue.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),

            // ناوەڕۆکی سەرەکی ڕێک لە ناوەڕاستی شاشە
            SafeArea(
              child: SizedBox.expand(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 28,
                    vertical: 24,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      const Spacer(flex: 3),

                      // لۆگۆ بە ئەنیمەیشنی شەپۆل و قەڵغانی شوشەیی
                      FadeTransition(
                        opacity: _fadeAnim,
                        child: ScaleTransition(
                          scale: _scaleAnim,
                          child: SizedBox(
                            width: 184,
                            height: 184,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                AnimatedBuilder(
                                  animation: _pulseCtrl,
                                  builder: (_, _) {
                                    final v = _pulseCtrl.value;
                                    final size = 116 + (v * 68);
                                    final alpha =
                                        (1 - v) * (isDark ? 0.28 : 0.20);
                                    return Container(
                                      width: size,
                                      height: size,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(
                                          34 + (v * 20),
                                        ),
                                        border: Border.all(
                                          color: AppTheme.primaryRed
                                              .withValues(alpha: alpha),
                                          width: 2,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                                Container(
                                  width: 124,
                                  height: 124,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(36),
                                    color: AppTheme.primaryRed.withValues(
                                      alpha: isDark ? 0.14 : 0.10,
                                    ),
                                    border: Border.all(
                                      color: AppTheme.primaryRed.withValues(
                                        alpha: isDark ? 0.35 : 0.25,
                                      ),
                                      width: 1.4,
                                    ),
                                  ),
                                ),
                                Container(
                                  width: 98,
                                  height: 98,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(28),
                                    gradient: const LinearGradient(
                                      colors: [
                                        Color(0xFFFF4D5E),
                                        Color(0xFFC81E32),
                                      ],
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                    ),
                                    border: Border.all(
                                      color:
                                          Colors.white.withValues(alpha: 0.28),
                                      width: 1.5,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: AppTheme.primaryRed.withValues(
                                          alpha: isDark ? 0.45 : 0.30,
                                        ),
                                        blurRadius: 28,
                                        offset: const Offset(0, 10),
                                      ),
                                    ],
                                  ),
                                  child: const Icon(
                                    Icons.health_and_safety_rounded,
                                    size: 54,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 22),

                      // ناونیشان و ژێرناونیشان
                      FadeTransition(
                        opacity: _fadeAnim,
                        child: SlideTransition(
                          position: _slideAnim,
                          child: Column(
                            children: [
                              Text(
                                app.t('app_title'),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: AppTheme.textPrimary(context),
                                  fontSize: 30,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: -0.3,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                _subtitle(app.language),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: AppTheme.textSecondary(context),
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w500,
                                  height: 1.45,
                                ),
                              ),
                              const SizedBox(height: 18),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 7,
                                ),
                                decoration: BoxDecoration(
                                  color: AppTheme.surface(context),
                                  borderRadius: BorderRadius.circular(30),
                                  border: Border.all(
                                    color: AppTheme.border(context),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.location_on_rounded,
                                      size: 14,
                                      color: AppTheme.primaryRed,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      _cityTag(app.language),
                                      style: TextStyle(
                                        color: AppTheme.textSecondary(context),
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      const Spacer(flex: 3),

                      // هێڵی بارکردنی ناسک لە خوارەوە
                      SizedBox(
                        width: 150,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: AnimatedBuilder(
                            animation: _progressCtrl,
                            builder: (_, _) => LinearProgressIndicator(
                              value: _progressCtrl.value,
                              minHeight: 4,
                              backgroundColor: AppTheme.border(context),
                              valueColor: const AlwaysStoppedAnimation<Color>(
                                AppTheme.primaryRed,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        app.t('developer_name'),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppTheme.textSecondary(context)
                              .withValues(alpha: 0.65),
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}