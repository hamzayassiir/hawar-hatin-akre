import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/services/notification_service.dart';
import '../../core/theme/app_theme.dart';

typedef _ReminderMap = Map<String, dynamic>;
typedef _LangMap = Map<String, String>;

class MedicineReminderScreen extends StatefulWidget {
  const MedicineReminderScreen({super.key});

  @override
  State<MedicineReminderScreen> createState() => _MedicineReminderScreenState();
}

class _MedicineReminderScreenState extends State<MedicineReminderScreen> {
  List<_ReminderMap> _reminders = [];

  String _tr(AppController app, String key) {
    const Map<AppLanguage, _LangMap> texts = {
      AppLanguage.sorani: {
        'title': 'بیرخەرەوەی کاتی دەرمان',
        'add_btn': 'دەرمانی نوێ',
        'test_tip': 'تاقیکردنەوەی زەنگ',
        'test_title': 'تاقیکردنەوەی بیرخەرەوەی دەرمان 💊',
        'test_body':
            'زەنگەکە بە سەرکەوتوویی کار دەکات! هەموو ڕۆژێک لە کاتی خۆیدا ئاگادارت دەکەینەوە.',
        'notif_title': 'کاتی خواردنی دەرمانە 💊',
        'empty_title': 'هیچ بیرخەرەوەیەکی دەرمانت دانەناوە',
        'empty_sub':
            'کاتەکانی خواردنی دەرمانەکانت لێرە تۆمار بکە؛ تەنانەت کاتێک بەرنامەکە داخراویشە لە کاتی خۆیدا ئاگادارت دەکاتەوە.',
        'sheet_add': 'زیادکردنی بیرخەرەوەی دەرمان',
        'sheet_edit': 'دەستکاریکردنی بیرخەرەوەی دەرمان',
        'name_label': 'ناوی دەرمان',
        'dose_label': 'بڕ یان تێبینی (بۆ نموونە: ١ حەب دوای نان)',
        'time_label': 'کاتی ڕۆژانە',
        'save_btn': 'پاشەکەوتکردن و چالاککردنی زەنگ',
        'saved_snack': 'بیرخەرەوەکە هەموو ڕۆژێک بۆ کاتژمێر',
        'saved_snack_end': 'دانرا ✓',
        'daily_badge': 'هەموو ڕۆژێک',
        'paused_badge': 'وەستێنراوە',
        'info_banner':
            'زەنگەکان هەموو ڕۆژێک لە کاتی دیاریکراودا لێدەدەن، تەنانەت کاتێک بەرنامەکە داخراوە.',
        'need_name': 'تکایە ناوی دەرمانەکە بنووسە.',
      },
      AppLanguage.badini: {
        'title': 'بیردانکا دەمێ دەرمانان',
        'add_btn': 'دەرمانێ نوی',
        'test_tip': 'تاقیکرنا زەنگێ',
        'test_title': 'تاقیکرنا بیردانکا دەرمانان 💊',
        'test_body':
            'زەنگ ب سەرکەفتی کار دکەت! هەر ڕۆژ د دەمێ خۆ دا دێ تە ئاگەهدار کەین.',
        'notif_title': 'دەمێ خوارنا دەرمانیە 💊',
        'empty_title': 'تە چ بیردانکێن دەرمانان نەدانانە',
        'empty_sub':
            'دەمێن خوارنا دەرمانێن خۆ ل ڤێرە تۆمار بکە؛ تەنانەت دەمێ بەرنامە گرتی بیت ژی د دەمێ خۆ دا دێ تە ئاگەهدار کەت.',
        'sheet_add': 'زێدەکرنا بیردانکا دەرمانی',
        'sheet_edit': 'دەستکاریکرنا بیردانکا دەرمانی',
        'name_label': 'ناڤێ دەرمانی',
        'dose_label': 'بڕ یان تێبینی (بۆ نموونە: ١ حەب پشتی نانی)',
        'time_label': 'دەمێ ڕۆژانە',
        'save_btn': 'پاشەکەوتکرن و چالاککرنا زەنگێ',
        'saved_snack': 'بیردانک هەر ڕۆژ بۆ دەمژمێر',
        'saved_snack_end': 'هاتە دانان ✓',
        'daily_badge': 'هەر ڕۆژ',
        'paused_badge': 'ڕاوەستیایە',
        'info_banner':
            'زەنگ هەر ڕۆژ د دەمێ دیارکری دا لێدەن، تەنانەت دەمێ بەرنامە گرتی بیت.',
        'need_name': 'هیڤیە ناڤێ دەرمانی بنڤیسە.',
      },
      AppLanguage.arabic: {
        'title': 'تذكير مواعيد الأدوية',
        'add_btn': 'دواء جديد',
        'test_tip': 'اختبار التنبيه',
        'test_title': 'اختبار تذكير الدواء 💊',
        'test_body': 'التنبيه يعمل بنجاح! سنذكرك يومياً في الموعد المحدد.',
        'notif_title': 'حان موعد تناول الدواء 💊',
        'empty_title': 'لم تقم بإضافة أي تذكير للأدوية بعد',
        'empty_sub':
            'سجّل أوقات أدويتك هنا ليصلك تنبيه دقيق يومياً حتى عندما يكون التطبيق مغلقاً.',
        'sheet_add': 'إضافة تذكير دواء',
        'sheet_edit': 'تعديل تذكير الدواء',
        'name_label': 'اسم الدواء',
        'dose_label': 'الجرعة أو الملاحظة (مثال: حبة واحدة بعد الأكل)',
        'time_label': 'الوقت اليومي',
        'save_btn': 'حفظ وتفعيل التنبيه',
        'saved_snack': 'تم ضبط التنبيه اليومي للساعة',
        'saved_snack_end': '✓',
        'daily_badge': 'يومياً',
        'paused_badge': 'متوقف',
        'info_banner':
            'تعمل التنبيهات تلقائياً كل يوم في موعدها المحدد حتى عند إغلاق التطبيق.',
        'need_name': 'يرجى إدخال اسم الدواء.',
      },
      AppLanguage.english: {
        'title': 'Medicine Reminders',
        'add_btn': 'Add Medicine',
        'test_tip': 'Test Alarm',
        'test_title': 'Medicine Reminder Test 💊',
        'test_body':
            'Alarms are working properly! You will be notified daily on time.',
        'notif_title': 'Time to take your medicine 💊',
        'empty_title': 'No medicine reminders yet',
        'empty_sub':
            'Add your daily medication schedule here to get on-time alerts even when the app is closed.',
        'sheet_add': 'Add Medicine Reminder',
        'sheet_edit': 'Edit Medicine Reminder',
        'name_label': 'Medicine Name',
        'dose_label': 'Dose or note (e.g. 1 pill after meal)',
        'time_label': 'Daily Time',
        'save_btn': 'Save & Enable Alarm',
        'saved_snack': 'Daily reminder scheduled for',
        'saved_snack_end': '✓',
        'daily_badge': 'Daily',
        'paused_badge': 'Paused',
        'info_banner':
            'Reminders trigger automatically every day on time, even when the app is closed.',
        'need_name': 'Please enter the medicine name.',
      },
    };
    return texts[app.language]?[key] ?? texts[AppLanguage.sorani]![key]!;
  }

  @override
  void initState() {
    super.initState();
    _loadReminders();
  }

  int _generateSafeId() {
    final base = DateTime.now().millisecondsSinceEpoch % 100000000;
    return base < 1000 ? base + 10000 : base;
  }

  Future<void> _loadReminders() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('medicine_reminders');
    if (raw == null || raw.isEmpty) return;

    final rawList = jsonDecode(raw) as List;
    final List<_ReminderMap> decoded = [];
    for (final e in rawList) {
      decoded.add(_ReminderMap.from(e as Map));
    }

    bool needsSave = false;
    for (int i = 0; i < decoded.length; i++) {
      if (decoded[i]['id'] == null) {
        decoded[i]['id'] = 50000 + i;
        needsSave = true;
      }
    }

    if (mounted) {
      setState(() => _reminders = decoded);
    }

    if (needsSave) {
      await _saveReminders();
    }
    await NotificationService.instance.rescheduleAllSavedReminders();
  }

  Future<void> _saveReminders() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('medicine_reminders', jsonEncode(_reminders));
  }

  Future<void> _scheduleItem(_ReminderMap item, AppController app) async {
    final id = (item['id'] as num).toInt();
    if (item['enabled'] == true) {
      await NotificationService.instance.scheduleDailyMedicineReminder(
        id: id,
        medicineName: '${item['name'] ?? ''}',
        dose: '${item['dose'] ?? ''}',
        hour: (item['hour'] as num).toInt(),
        minute: (item['minute'] as num).toInt(),
        title: _tr(app, 'notif_title'),
      );
    } else {
      await NotificationService.instance.cancelMedicineReminder(id);
    }
  }

  void _openReminderSheet(AppController app, {int? editIndex}) {
    final existing = editIndex != null ? _reminders[editIndex] : null;
    final nameCtrl = TextEditingController(
      text: existing != null ? '${existing['name'] ?? ''}' : '',
    );
    final doseCtrl = TextEditingController(
      text: existing != null ? '${existing['dose'] ?? ''}' : '',
    );
    TimeOfDay selectedTime = existing != null
        ? TimeOfDay(
            hour: (existing['hour'] as num).toInt(),
            minute: (existing['minute'] as num).toInt(),
          )
        : TimeOfDay.now();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surface(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
        child: StatefulBuilder(
          builder: (ctx, setModalState) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: AppTheme.border(ctx),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              Text(
                editIndex == null
                    ? _tr(app, 'sheet_add')
                    : _tr(app, 'sheet_edit'),
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textPrimary(ctx),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: nameCtrl,
                decoration: InputDecoration(
                  labelText: _tr(app, 'name_label'),
                  prefixIcon: const Icon(Icons.medication_rounded),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: doseCtrl,
                decoration: InputDecoration(
                  labelText: _tr(app, 'dose_label'),
                  prefixIcon: const Icon(Icons.notes_rounded),
                ),
              ),
              const SizedBox(height: 14),
              InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () async {
                  final picked = await showTimePicker(
                    context: ctx,
                    initialTime: selectedTime,
                  );
                  if (picked != null) {
                    setModalState(() => selectedTime = picked);
                  }
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.accentBlue.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: AppTheme.accentBlue.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.alarm_rounded,
                        color: AppTheme.accentBlue,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _tr(app, 'time_label'),
                          style: TextStyle(
                            color: AppTheme.textSecondary(ctx),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Text(
                        selectedTime.format(ctx),
                        style: const TextStyle(
                          color: AppTheme.accentBlue,
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.accentGreen,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                ),
                onPressed: () async {
                  final name = nameCtrl.text.trim();
                  if (name.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(_tr(app, 'need_name')),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                    return;
                  }

                  final id = existing != null
                      ? (existing['id'] as num).toInt()
                      : _generateSafeId();

                  final _ReminderMap item = {
                    'id': id,
                    'name': name,
                    'dose': doseCtrl.text.trim(),
                    'hour': selectedTime.hour,
                    'minute': selectedTime.minute,
                    'enabled': true,
                  };

                  setState(() {
                    if (editIndex != null) {
                      _reminders[editIndex] = item;
                    } else {
                      _reminders.add(item);
                    }
                  });

                  await _saveReminders();
                  await _scheduleItem(item, app);

                  if (ctx.mounted) Navigator.pop(ctx);
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          '${_tr(app, 'saved_snack')} ${selectedTime.format(context)} ${_tr(app, 'saved_snack_end')}',
                        ),
                        backgroundColor: AppTheme.accentGreen,
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  }
                },
                icon: const Icon(Icons.notifications_active_rounded, size: 18),
                label: Text(_tr(app, 'save_btn')),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final isDark = AppTheme.isDark(context);

    return Scaffold(
      backgroundColor: AppTheme.bg(context),
      appBar: AppBar(
        title: Text(_tr(app, 'title')),
        actions: [
          IconButton(
            tooltip: _tr(app, 'test_tip'),
            icon: const Icon(Icons.notifications_active_outlined),
            onPressed: () => NotificationService.instance.showLocalAlert(
              title: _tr(app, 'test_title'),
              body: _tr(app, 'test_body'),
              isReminder: true,
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppTheme.accentGreen,
        foregroundColor: Colors.white,
        onPressed: () => _openReminderSheet(app),
        icon: const Icon(Icons.alarm_add_rounded),
        label: Text(_tr(app, 'add_btn')),
      ),
      body: Column(
        children: [
          Container(
            margin: const EdgeInsets.fromLTRB(16, 12, 16, 6),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: BoxDecoration(
              color:
                  AppTheme.accentBlue.withValues(alpha: isDark ? 0.14 : 0.08),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AppTheme.accentBlue.withValues(alpha: 0.3),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.alarm_on_rounded,
                  color: AppTheme.accentBlue,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _tr(app, 'info_banner'),
                    style: TextStyle(
                      color: AppTheme.textSecondary(context),
                      fontSize: 12.2,
                      fontWeight: FontWeight.w600,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _reminders.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(28),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              color:
                                  AppTheme.accentGreen.withValues(alpha: 0.12),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.medication_liquid_rounded,
                              size: 44,
                              color: AppTheme.accentGreen,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            _tr(app, 'empty_title'),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.textPrimary(context),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _tr(app, 'empty_sub'),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13,
                              color: AppTheme.textSecondary(context),
                              height: 1.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 92),
                    itemCount: _reminders.length,
                    itemBuilder: (context, i) {
                      final r = _reminders[i];
                      final enabled = r['enabled'] == true;
                      final time = TimeOfDay(
                        hour: (r['hour'] as num).toInt(),
                        minute: (r['minute'] as num).toInt(),
                      );
                      final dose = '${r['dose'] ?? ''}'.trim();
                      final accent =
                          enabled ? AppTheme.accentGreen : Colors.grey;

                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: AppTheme.surface(context),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: enabled
                                ? AppTheme.accentGreen.withValues(alpha: 0.35)
                                : AppTheme.border(context),
                          ),
                        ),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(20),
                          onTap: () => _openReminderSheet(app, editIndex: i),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(11),
                                  decoration: BoxDecoration(
                                    color: accent.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Icon(
                                    Icons.medication_rounded,
                                    color: accent,
                                    size: 24,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${r['name'] ?? ''}',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 15,
                                          color: AppTheme.textPrimary(context),
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Row(
                                        children: [
                                          Icon(
                                            Icons.access_time_filled_rounded,
                                            size: 14,
                                            color: accent,
                                          ),
                                          const SizedBox(width: 5),
                                          Text(
                                            time.format(context),
                                            style: TextStyle(
                                              fontWeight: FontWeight.w800,
                                              fontSize: 13,
                                              color: accent,
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 7,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: accent.withValues(
                                                alpha: 0.12,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            child: Text(
                                              enabled
                                                  ? _tr(app, 'daily_badge')
                                                  : _tr(app, 'paused_badge'),
                                              style: TextStyle(
                                                fontSize: 10.5,
                                                fontWeight: FontWeight.w700,
                                                color: accent,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      if (dose.isNotEmpty) ...[
                                        const SizedBox(height: 4),
                                        Text(
                                          dose,
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: AppTheme.textSecondary(
                                              context,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                Switch(
                                  value: enabled,
                                  activeThumbColor: AppTheme.accentGreen,
                                  onChanged: (v) async {
                                    setState(
                                      () => _reminders[i]['enabled'] = v,
                                    );
                                    await _saveReminders();
                                    await _scheduleItem(_reminders[i], app);
                                  },
                                ),
                                IconButton(
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                    color: AppTheme.primaryRed,
                                    size: 20,
                                  ),
                                  onPressed: () async {
                                    final id =
                                        (_reminders[i]['id'] as num).toInt();
                                    setState(() => _reminders.removeAt(i));
                                    await _saveReminders();
                                    await NotificationService.instance
                                        .cancelMedicineReminder(id);
                                  },
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}