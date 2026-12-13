import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/theme/app_theme.dart';

class OnboardingScreen extends StatefulWidget {
  final VoidCallback onFinished;
  const OnboardingScreen({super.key, required this.onFinished});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _controller = PageController();
  int _page = 0;

  final _pages = const [
    (
      icon: Icons.sos_rounded,
      color: AppTheme.primaryRed,
      title: 'فریاکەوتنی خێرا (SOS)',
      desc: 'بە داگرتنی دوگمەی SOS شوێنی GPSـەکەت ڕاستەوخۆ بۆ تیمەکان دەنێردرێت، و لە کاتی نەبوونی ئینتەرنێت دەتوانیت بە SMS بینێریت.',
    ),
    (
      icon: Icons.bloodtype_rounded,
      color: AppTheme.darkRed,
      title: 'بانکی خوێن و دەرمانخانەکان',
      desc: 'بە خێرایی بەپێی گرووپی خوێن و ناوچەکانی ئاکرێ بگەڕێ، و دەرمانخانە ئێشکگرەکان و کرێنەکان لەسەر نەخشە ببینە.',
    ),
    (
      icon: Icons.medical_information_rounded,
      color: AppTheme.secondaryBlue,
      title: 'کارتی پزیشکیی دیجیتاڵی',
      desc: 'گرووپی خوێن و ژمارەی کەسی نزیکت (ICE) پاشەکەوت بکە تا لە کاتی تەنگانەدا هەموو زانیارییەکانت ئامادە بن.',
    ),
  ];

  Future<void> _complete() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('seen_onboarding', true);
    widget.onFinished();
  }

  @override
  Widget build(BuildContext context) {
    final isLast = _page == _pages.length - 1;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                onPressed: _complete,
                child: const Text('تێپەڕاندن'),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: _pages.length,
                onPageChanged: (i) => setState(() => _page = i),
                itemBuilder: (context, index) {
                  final item = _pages[index];
                  return Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircleAvatar(
                          radius: 56,
                          backgroundColor: item.color.withValues(alpha: 0.12),
                          child: Icon(item.icon, size: 60, color: item.color),
                        ),
                        const SizedBox(height: 28),
                        Text(
                          item.title,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          item.desc,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 15,
                            height: 1.6,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                _pages.length,
                (i) => Container(
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: _page == i ? 22 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: _page == i
                        ? AppTheme.primaryRed
                        : Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(24),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    if (isLast) {
                      _complete();
                    } else {
                      _controller.nextPage(
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeInOut,
                      );
                    }
                  },
                  child: Text(isLast ? 'دەستپێکردن' : 'دواتر'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}