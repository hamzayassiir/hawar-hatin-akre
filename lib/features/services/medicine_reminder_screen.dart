import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/theme/app_theme.dart';

class MedicineReminderScreen extends StatefulWidget {
  const MedicineReminderScreen({super.key});

  @override
  State<MedicineReminderScreen> createState() => _MedicineReminderScreenState();
}

class _MedicineReminderScreenState extends State<MedicineReminderScreen> {
  final _notifications = FlutterLocalNotificationsPlugin();
  List _reminders = [];
  Timer? _checkTimer;

  @override
  void initState() {
    super.initState();
    _loadReminders();
    _checkTimer = Timer.periodic(const Duration(minutes: 1), (_) => _checkDue());
  }

  @override
  void dispose() {
    _checkTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadReminders() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('medicine_reminders');
    if (raw != null && mounted) {
      setState(() {
        _reminders = List.from(jsonDecode(raw));
      });
    }
  }

  Future<void> _saveReminders() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('medicine_reminders', jsonEncode(_reminders));
  }

  Future<void> _showNotification(String name, String dose) async {
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'medicine_reminders',
        'بیرخەرەوەی دەرمان',
        importance: Importance.max,
        priority: Priority.high,
      ),
    );
    await _notifications.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      'کاتی خواردنی دەرمانە 💊',
      '$name ${dose.isEmpty ? '' : '($dose)'}',
      details,
    );
  }

  Future<void> _checkDue() async {
    final now = TimeOfDay.now();
    for (final r in _reminders) {
      if (r['enabled'] == true &&
          r['hour'] == now.hour &&
          r['minute'] == now.minute) {
        await _showNotification('${r['name']}', '${r['dose'] ?? ''}');
      }
    }
  }

  void _openAddSheet() {
    final nameCtrl = TextEditingController();
    final doseCtrl = TextEditingController();
    TimeOfDay selectedTime = TimeOfDay.now();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
        ),
        child: StatefulBuilder(
          builder: (ctx, setModalState) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'زیادکردنی بیرخەرەوەی دەرمان',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'ناوی دەرمان',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: doseCtrl,
                decoration: const InputDecoration(
                  labelText: 'بڕ یان تێبینی (بۆ نموونە: ١ حەب دوای نان)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () async {
                  final picked = await showTimePicker(
                    context: ctx,
                    initialTime: selectedTime,
                  );
                  if (picked != null) {
                    setModalState(() => selectedTime = picked);
                  }
                },
                icon: const Icon(Icons.access_time_rounded),
                label: Text('کات: ${selectedTime.format(ctx)}'),
              ),
              const SizedBox(height: 14),
              ElevatedButton(
                onPressed: () async {
                  if (nameCtrl.text.trim().isEmpty) return;
                  setState(() {
                    _reminders.add({
                      'name': nameCtrl.text.trim(),
                      'dose': doseCtrl.text.trim(),
                      'hour': selectedTime.hour,
                      'minute': selectedTime.minute,
                      'enabled': true,
                    });
                  });
                  await _saveReminders();
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                child: const Text('پاشەکەوتکردن'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('بیرخەرەوەی کاتی دەرمان')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppTheme.secondaryBlue,
        foregroundColor: Colors.white,
        onPressed: _openAddSheet,
        icon: const Icon(Icons.alarm_add_rounded),
        label: const Text('دەرمانی نوێ'),
      ),
      body: _reminders.isEmpty
          ? const Center(
              child: Text('هیچ بیرخەرەوەیەکی دەرمانت دانەناوە.'),
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
              itemCount: _reminders.length,
              itemBuilder: (context, i) {
                final r = _reminders[i];
                final time = TimeOfDay(
                  hour: r['hour'] as int,
                  minute: r['minute'] as int,
                );
                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: AppTheme.secondaryBlue,
                      child: Icon(Icons.medication_rounded, color: Colors.white),
                    ),
                    title: Text(
                      '${r['name']}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      'کاتژمێر ${time.format(context)}${'${r['dose']}'.isEmpty ? '' : ' • ${r['dose']}'}',
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Switch(
                          value: r['enabled'] == true,
                          onChanged: (v) async {
                            setState(() => _reminders[i]['enabled'] = v);
                            await _saveReminders();
                          },
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline, color: Colors.red),
                          onPressed: () async {
                            setState(() => _reminders.removeAt(i));
                            await _saveReminders();
                          },
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}