import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/theme/app_theme.dart';

class FakeCallScreen extends StatefulWidget {
  const FakeCallScreen({super.key});

  @override
  State<FakeCallScreen> createState() => _FakeCallScreenState();
}

class _FakeCallScreenState extends State<FakeCallScreen> {
  final _callerCtrl = TextEditingController(text: 'باوکم');
  int _delaySeconds = 5;
  int _countdown = 0;
  String _state = 'setup'; // setup, waiting, ringing, active
  int _callSeconds = 0;
  Timer? _timer;
  Timer? _ringTimer;

  @override
  void dispose() {
    _timer?.cancel();
    _ringTimer?.cancel();
    super.dispose();
  }

  void _scheduleCall() {
    setState(() {
      _state = 'waiting';
      _countdown = _delaySeconds;
    });
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_countdown <= 1) {
        t.cancel();
        _startRinging();
      } else {
        setState(() => _countdown--);
      }
    });
  }

  void _startRinging() {
    setState(() => _state = 'ringing');
    _ringTimer?.cancel();
    _ringTimer = Timer.periodic(const Duration(milliseconds: 900), (_) {
      SystemSound.play(SystemSoundType.alert);
      HapticFeedback.heavyImpact();
    });
  }

  void _answerCall() {
    _ringTimer?.cancel();
    setState(() {
      _state = 'active';
      _callSeconds = 0;
    });
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _callSeconds++);
    });
  }

  void _endCall() {
    _timer?.cancel();
    _ringTimer?.cancel();
    setState(() {
      _state = 'setup';
      _callSeconds = 0;
    });
  }

  String _formatDuration(int sec) {
    final m = (sec ~/ 60).toString().padLeft(2, '0');
    final s = (sec % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    if (_state == 'ringing' || _state == 'active') {
      return Scaffold(
        backgroundColor: const Color(0xFF0F172A),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  children: [
                    const CircleAvatar(
                      radius: 48,
                      backgroundColor: Colors.white12,
                      child: Icon(Icons.person_rounded, size: 54, color: Colors.white),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      _callerCtrl.text.trim().isEmpty
                          ? 'پەیوەندیی گرنگ'
                          : _callerCtrl.text.trim(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _state == 'ringing'
                          ? 'پەیوەندیی هاتوو...'
                          : _formatDuration(_callSeconds),
                      style: const TextStyle(color: Colors.white70, fontSize: 16),
                    ),
                  ],
                ),
                if (_state == 'ringing')
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      FloatingActionButton.large(
                        heroTag: 'decline',
                        backgroundColor: Colors.red,
                        onPressed: _endCall,
                        child: const Icon(Icons.call_end_rounded, color: Colors.white),
                      ),
                      FloatingActionButton.large(
                        heroTag: 'answer',
                        backgroundColor: Colors.green,
                        onPressed: _answerCall,
                        child: const Icon(Icons.call_rounded, color: Colors.white),
                      ),
                    ],
                  )
                else
                  FloatingActionButton.large(
                    heroTag: 'hangup',
                    backgroundColor: Colors.red,
                    onPressed: _endCall,
                    child: const Icon(Icons.call_end_rounded, color: Colors.white),
                  ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('پەیوەندیی خەیاڵی (Fake Call)')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: _state == 'waiting'
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.ring_volume_rounded,
                      size: 64,
                      color: AppTheme.secondaryBlue,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'پەیوەندییەکە دوای $_countdown چرکە دێت...',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 20),
                    OutlinedButton(
                      onPressed: _endCall,
                      child: const Text('هەڵوەشاندنەوە'),
                    ),
                  ],
                ),
              )
            : ListView(
                children: [
                  const Text(
                    'ئەگەر شەوانە بە تەنها بوویت یان لە تاکسیدا هەستت بە مەترسی کرد، ئەمە دابگرە تا دوای چەند چرکەیەک مۆبایلەکەت زەنگ لێبدات وەک ئەوەی کەسێکی نزیکت پەیوەندیت پێوە بکات.',
                    style: TextStyle(color: Colors.grey, height: 1.6),
                  ),
                  const SizedBox(height: 18),
                  TextField(
                    controller: _callerCtrl,
                    decoration: const InputDecoration(
                      labelText: 'ناوی پەیوەندیکار (بۆ نموونە: باوکم / براکەم)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'دوای چەند چرکە زەنگ لێبدات؟',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    children: [5, 10, 20, 30]
                        .map(
                          (s) => ChoiceChip(
                            label: Text('$s چرکە'),
                            selected: _delaySeconds == s,
                            selectedColor: AppTheme.secondaryBlue,
                            labelStyle: TextStyle(
                              color: _delaySeconds == s ? Colors.white : null,
                            ),
                            onSelected: (_) => setState(() => _delaySeconds = s),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green.shade700,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    onPressed: _scheduleCall,
                    icon: const Icon(Icons.phone_in_talk_rounded),
                    label: const Text('دەستپێکردنی پەیوەندیی خەیاڵی'),
                  ),
                ],
              ),
      ),
    );
  }
}