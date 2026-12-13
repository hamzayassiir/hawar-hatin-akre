import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/theme/app_theme.dart';

class AkreMapScreen extends StatefulWidget {
  const AkreMapScreen({super.key});

  @override
  State<AkreMapScreen> createState() => _AkreMapScreenState();
}

class _AkreMapScreenState extends State<AkreMapScreen> {
  final MapController _mapController = MapController();
  static const LatLng _akreCenter = LatLng(36.7414, 43.8933);

  Future<void> _openDirections(double lat, double lng) async {
    final uri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng',
    );
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  void _openAddRoadAlertSheet() {
    final noteCtrl = TextEditingController();
    String alertType = 'ڕووداوی هاتووچۆ';
    bool sending = false;

    const types = [
      'ڕووداوی هاتووچۆ',
      'داخرانی ڕێگا',
      'بەفر و تەمومژ',
      'قەرەباڵغیی زۆر',
    ];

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
                'ئاگادارکردنەوەی شۆفێران لەسەر نەخشە',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: alertType,
                decoration: const InputDecoration(
                  labelText: 'جۆری هۆشداری',
                  border: OutlineInputBorder(),
                ),
                items: types
                    .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                    .toList(),
                onChanged: (v) =>
                    setModalState(() => alertType = v ?? types[0]),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: noteCtrl,
                decoration: const InputDecoration(
                  labelText: 'تێبینی کورت (بۆ نموونە: ڕێگای سەرەکی دهۆک)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 14),
              ElevatedButton.icon(
                onPressed: sending
                    ? null
                    : () async {
                        setModalState(() => sending = true);
                        double lat = _akreCenter.latitude;
                        double lng = _akreCenter.longitude;
                        try {
                          var perm = await Geolocator.checkPermission();
                          if (perm == LocationPermission.denied) {
                            perm = await Geolocator.requestPermission();
                          }
                          final pos = await Geolocator.getCurrentPosition();
                          lat = pos.latitude;
                          lng = pos.longitude;
                        } catch (_) {}

                        await FirebaseFirestore.instance
                            .collection('road_alerts')
                            .add({
                          'type': alertType,
                          'note': noteCtrl.text.trim(),
                          'lat': lat,
                          'lng': lng,
                          'createdAt': FieldValue.serverTimestamp(),
                        });
                        if (ctx.mounted) Navigator.pop(ctx);
                      },
                icon: const Icon(Icons.add_location_alt_rounded),
                label: Text(
                  sending ? 'دادەنرێت...' : 'دانانی هۆشداری لە شوێنی ئێستام',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showMarkerInfo(String title, String subtitle, double lat, double lng) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            if (subtitle.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(subtitle),
            ],
            const SizedBox(height: 14),
            ElevatedButton.icon(
              onPressed: () => _openDirections(lat, lng),
              icon: const Icon(Icons.directions_rounded),
              label: const Text('ڕێنمایی ڕێگا (Google Maps)'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final threeHoursAgo = Timestamp.fromDate(
      DateTime.now().subtract(const Duration(hours: 3)),
    );

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: Colors.orange.shade800,
        foregroundColor: Colors.white,
        onPressed: _openAddRoadAlertSheet,
        icon: const Icon(Icons.warning_amber_rounded),
        label: const Text('هۆشداریی ڕێگا'),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('road_alerts')
            .where('createdAt', isGreaterThan: threeHoursAgo)
            .snapshots(),
        builder: (context, roadSnap) {
          return StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('pharmacies')
                .where('isOnDuty', isEqualTo: true)
                .snapshots(),
            builder: (context, phSnap) {
              final markers = <Marker>[
                // نەخۆشخانەی گوڵان
                Marker(
                  point: const LatLng(36.7438, 43.8892),
                  width: 44,
                  height: 44,
                  child: GestureDetector(
                    onTap: () => _showMarkerInfo(
                      'نەخۆشخانەی فریاکەوتنی گوڵان - ئاکرێ',
                      'فریاکەوتنی ٢٤ کاتژمێری (١٢٢)',
                      36.7438,
                      43.8892,
                    ),
                    child: const CircleAvatar(
                      backgroundColor: AppTheme.primaryRed,
                      child: Icon(Icons.local_hospital_rounded, color: Colors.white),
                    ),
                  ),
                ),
              ];

              // دەرمانخانە ئێشکگرەکان
              for (final doc in phSnap.data?.docs ?? []) {
                final d = doc.data() as Map<String, dynamic>;
                final lat = (d['lat'] as num?)?.toDouble();
                final lng = (d['lng'] as num?)?.toDouble();
                if (lat != null && lng != null) {
                  markers.add(
                    Marker(
                      point: LatLng(lat, lng),
                      width: 42,
                      height: 42,
                      child: GestureDetector(
                        onTap: () => _showMarkerInfo(
                          'دەرمانخانەی ئێشکگر: ${d['name'] ?? ''}',
                          '${d['area'] ?? ''} • ${d['phone'] ?? ''}',
                          lat,
                          lng,
                        ),
                        child: CircleAvatar(
                          backgroundColor: Colors.green.shade700,
                          child: const Icon(Icons.local_pharmacy_rounded, color: Colors.white, size: 20),
                        ),
                      ),
                    ),
                  );
                }
              }

              // هۆشدارییەکانی شۆفێران (٣ کاتژمێری دوایی)
              for (final doc in roadSnap.data?.docs ?? []) {
                final d = doc.data() as Map<String, dynamic>;
                final lat = (d['lat'] as num?)?.toDouble();
                final lng = (d['lng'] as num?)?.toDouble();
                if (lat != null && lng != null) {
                  markers.add(
                    Marker(
                      point: LatLng(lat, lng),
                      width: 44,
                      height: 44,
                      child: GestureDetector(
                        onTap: () => _showMarkerInfo(
                          '⚠️ ${d['type'] ?? 'هۆشداریی ڕێگا'}',
                          '${d['note'] ?? ''}',
                          lat,
                          lng,
                        ),
                        child: CircleAvatar(
                          backgroundColor: Colors.orange.shade800,
                          child: const Icon(Icons.warning_rounded, color: Colors.white, size: 22),
                        ),
                      ),
                    ),
                  );
                }
              }

              return FlutterMap(
                mapController: _mapController,
                options: const MapOptions(
                  initialCenter: _akreCenter,
                  initialZoom: 13.5,
                ),
                children: [
                  TileLayer(
                    urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.akre.hawarhatin_akre',
                  ),
                  MarkerLayer(markers: markers),
                ],
              );
            },
          );
        },
      ),
    );
  }
}