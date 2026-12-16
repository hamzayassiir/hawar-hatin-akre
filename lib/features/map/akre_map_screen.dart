import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/theme/app_theme.dart';

enum _MapStyle { standard, dark, satellite }

class _SearchPlace {
  final String name;
  final String subtitle;
  final LatLng point;
  final IconData icon;
  final Color color;

  const _SearchPlace({
    required this.name,
    required this.subtitle,
    required this.point,
    required this.icon,
    required this.color,
  });
}

class AkreMapScreen extends StatefulWidget {
  const AkreMapScreen({super.key});

  @override
  State<AkreMapScreen> createState() => _AkreMapScreenState();
}

class _AkreMapScreenState extends State<AkreMapScreen> {
  final MapController _mapController = MapController();
  final TextEditingController _searchCtrl = TextEditingController();
  final FocusNode _searchFocus = FocusNode();
  static const LatLng _akreCenter = LatLng(36.7414, 43.8933);

  static const List<_SearchPlace> _akrePlaces = [
    _SearchPlace(
      name: 'نەخۆشخانەی فریاکەوتنی گوڵان - ئاکرێ',
      subtitle: 'نەخۆشخانە • فریاکەوتنی ٢٤ کاتژمێری',
      point: LatLng(36.7438, 43.8892),
      icon: Icons.local_hospital_rounded,
      color: AppTheme.primaryRed,
    ),
    _SearchPlace(
      name: 'سەنتەری شاری ئاکرێ و بازاڕ',
      subtitle: 'ناوەندی شار • ئاکرێ',
      point: LatLng(36.7414, 43.8933),
      icon: Icons.location_city_rounded,
      color: AppTheme.accentBlue,
    ),
    _SearchPlace(
      name: 'قەڵای ئاکرێ',
      subtitle: 'شوێنەوار • ئاکرێ',
      point: LatLng(36.7466, 43.8938),
      icon: Icons.fort_rounded,
      color: Colors.amber,
    ),
    _SearchPlace(
      name: 'سەیرانگای سیپێ - ئاکرێ',
      subtitle: 'شوێنی گەشتیاری • ئاکرێ',
      point: LatLng(36.7495, 43.8955),
      icon: Icons.park_rounded,
      color: Colors.green,
    ),
    _SearchPlace(
      name: 'گەڕەکی گورەڤا',
      subtitle: 'گەڕەک • ئاکرێ',
      point: LatLng(36.7455, 43.8860),
      icon: Icons.home_work_rounded,
      color: AppTheme.accentBlue,
    ),
    _SearchPlace(
      name: 'گەڕەکی ئازادی',
      subtitle: 'گەڕەک • ئاکرێ',
      point: LatLng(36.7375, 43.8910),
      icon: Icons.home_work_rounded,
      color: AppTheme.accentBlue,
    ),
    _SearchPlace(
      name: 'گەڕەکی نەورۆز',
      subtitle: 'گەڕەک • ئاکرێ',
      point: LatLng(36.7360, 43.8980),
      icon: Icons.home_work_rounded,
      color: AppTheme.accentBlue,
    ),
    _SearchPlace(
      name: 'گەڕەکی گوڵان',
      subtitle: 'گەڕەک • ئاکرێ',
      point: LatLng(36.7425, 43.8850),
      icon: Icons.home_work_rounded,
      color: AppTheme.accentBlue,
    ),
    _SearchPlace(
      name: 'گەڕەکی ڕاپەڕین',
      subtitle: 'گەڕەک • ئاکرێ',
      point: LatLng(36.7340, 43.8870),
      icon: Icons.home_work_rounded,
      color: AppTheme.accentBlue,
    ),
    _SearchPlace(
      name: 'زانکۆی ئاکرێ',
      subtitle: 'خوێندنی باڵا • ئاکرێ',
      point: LatLng(36.7305, 43.8960),
      icon: Icons.school_rounded,
      color: Colors.indigo,
    ),
    _SearchPlace(
      name: 'بەڕێوەبەرایەتی پۆلیسی ئاکرێ',
      subtitle: 'پۆلیس (١٠٤) • ئاکرێ',
      point: LatLng(36.7405, 43.8915),
      icon: Icons.local_police_rounded,
      color: Colors.blue,
    ),
    _SearchPlace(
      name: 'بەرگریی شارستانی و ئاگرکوژێنەوەی ئاکرێ',
      subtitle: 'ئاگرکوژێنەوە (١١٥) • ئاکرێ',
      point: LatLng(36.7392, 43.8948),
      icon: Icons.local_fire_department_rounded,
      color: Colors.deepOrange,
    ),
    _SearchPlace(
      name: 'گەراجی سەرەکی ئاکرێ',
      subtitle: 'گواستنەوە • ئاکرێ',
      point: LatLng(36.7358, 43.8925),
      icon: Icons.directions_bus_rounded,
      color: Colors.teal,
    ),
  ];

  late final Timestamp _threeHoursAgo;
  _MapStyle? _selectedStyle;
  String _activeFilter = 'all'; // all, hospital, pharmacy, alert

  LatLng? _userLocation;
  LatLng? _destination;
  String _destinationName = '';
  List<LatLng> _routePoints = [];
  double? _routeDistanceKm;
  double? _routeDurationMin;
  String _routeInstruction = '';
  String _travelMode = 'driving'; // driving | foot
  bool _loadingRoute = false;
  bool _locating = false;

  Timer? _searchDebounce;
  bool _showSearchResults = false;
  bool _searchingOnline = false;
  List<_SearchPlace> _onlineResults = [];
  List<_SearchPlace> _dynamicPharmacies = [];

  @override
  void initState() {
    super.initState();
    _threeHoursAgo = Timestamp.fromDate(
      DateTime.now().subtract(const Duration(hours: 3)),
    );
    _locateUser(moveCamera: false);
    _searchFocus.addListener(() {
      if (_searchFocus.hasFocus && mounted) {
        setState(() => _showSearchResults = true);
      }
    });
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchCtrl.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  _MapStyle _effectiveStyle(BuildContext context) {
    if (_selectedStyle != null) return _selectedStyle!;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark ? _MapStyle.dark : _MapStyle.standard;
  }

  String _tileUrl(_MapStyle style) {
    return switch (style) {
      // نوێترین وێنەی مانگی دەستکرد + ناوی شەقام و شوێنەکان
      _MapStyle.satellite =>
        'https://mt1.google.com/vt/lyrs=y&x={x}&y={y}&z={z}&hl=ar',
      // نوێترین نەخشەی شەقام و باڵەخانەکان (بۆ دۆخی ئاسایی و تاریک)
      _MapStyle.standard || _MapStyle.dark =>
        'https://mt1.google.com/vt/lyrs=m&x={x}&y={y}&z={z}&hl=ar',
    };
  }

  void _cycleMapStyle(BuildContext context) {
    final current = _effectiveStyle(context);
    final next = switch (current) {
      _MapStyle.standard => _MapStyle.dark,
      _MapStyle.dark => _MapStyle.satellite,
      _MapStyle.satellite => _MapStyle.standard,
    };
    setState(() => _selectedStyle = next);
  }

  void _onSearchChanged(String value) {
    setState(() => _showSearchResults = true);
    _searchDebounce?.cancel();

    final query = value.trim();
    if (query.length < 2) {
      setState(() {
        _onlineResults = [];
        _searchingOnline = false;
      });
      return;
    }

    _searchDebounce = Timer(const Duration(milliseconds: 500), () {
      _searchOnlineNominatim(query);
    });
  }

  Future<void> _searchOnlineNominatim(String query) async {
    if (!mounted) return;
    setState(() => _searchingOnline = true);

    final client = HttpClient()..connectionTimeout = const Duration(seconds: 6);
    try {
      final encoded = Uri.encodeQueryComponent('$query, Akre');
      final url = Uri.parse(
        'https://nominatim.openstreetmap.org/search'
        '?q=$encoded&format=json&limit=5&addressdetails=1'
        '&viewbox=43.70,36.88,44.10,36.58',
      );
      final req = await client.getUrl(url);
      req.headers.set('User-Agent', 'com.akre.hawarhatin_akre');
      req.headers.set('Accept-Language', 'ku,ar,en');
      final res = await req.close();

      if (res.statusCode == 200) {
        final raw = await res.transform(utf8.decoder).join();
        final list = jsonDecode(raw) as List<dynamic>;
        final found = <_SearchPlace>[];
        for (final item in list) {
          final m = item as Map<String, dynamic>;
          final lat = double.tryParse('${m['lat']}');
          final lon = double.tryParse('${m['lon']}');
          if (lat != null && lon != null) {
            final fullName = '${m['display_name'] ?? query}';
            final parts = fullName.split(',');
            final shortTitle = parts.first.trim();
            final sub = parts.length > 1 ? parts[1].trim() : 'ئاکرێ';
            found.add(
              _SearchPlace(
                name: shortTitle,
                subtitle: sub,
                point: LatLng(lat, lon),
                icon: Icons.place_rounded,
                color: AppTheme.primaryRed,
              ),
            );
          }
        }
        if (mounted) {
          setState(() => _onlineResults = found);
        }
      }
    } catch (_) {
      // لە وێب یان کاتی لاوازی ئینتەرنێت ئەنجامە ناوخۆییەکان کار دەکەن
    } finally {
      client.close();
      if (mounted) setState(() => _searchingOnline = false);
    }
  }

  List<_SearchPlace> _filteredSearchResults() {
    final q = _searchCtrl.text.trim().toLowerCase();
    final combinedLocal = [..._dynamicPharmacies, ..._akrePlaces];

    if (q.isEmpty) {
      return combinedLocal.take(6).toList();
    }

    final localMatches = combinedLocal.where((p) {
      return p.name.toLowerCase().contains(q) ||
          p.subtitle.toLowerCase().contains(q);
    }).toList();

    final seenNames = localMatches.map((e) => e.name.toLowerCase()).toSet();
    final merged = [...localMatches];
    for (final online in _onlineResults) {
      if (!seenNames.contains(online.name.toLowerCase())) {
        merged.add(online);
      }
    }
    return merged.take(8).toList();
  }

  void _selectSearchPlace(_SearchPlace place) {
    _searchFocus.unfocus();
    setState(() {
      _searchCtrl.text = place.name;
      _showSearchResults = false;
    });
    _mapController.move(place.point, 15.0);
    _buildRouteTo(place.point, place.name);
  }

  Future<LatLng?> _locateUser({bool moveCamera = true}) async {
    if (_locating) return _userLocation;
    setState(() => _locating = true);
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) return _userLocation;

      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        return _userLocation;
      }

      final pos = await Geolocator.getCurrentPosition();
      final loc = LatLng(pos.latitude, pos.longitude);
      if (mounted) {
        setState(() => _userLocation = loc);
        if (moveCamera) {
          _mapController.move(loc, 15.2);
        }
      }
      return loc;
    } catch (_) {
      return _userLocation;
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  String _translateManeuver(String? type, String? modifier) {
    if (type == 'arrive') return 'گەیشتیتە شوێنی مەبەست';
    if (type == 'roundabout' || type == 'rotary') {
      return 'بە ناو فەلەکەکەدا تێپەڕە';
    }
    return switch (modifier) {
      'left' || 'sharp left' => 'پێچ بکەرەوە بۆ لای چەپ',
      'slight left' => 'کەمێک بەرەو چەپ بڕۆ',
      'right' || 'sharp right' => 'پێچ بکەرەوە بۆ لای ڕاست',
      'slight right' => 'کەمێک بەرەو ڕاست بڕۆ',
      'uturn' => 'بگەڕێوە دواوە (U-Turn)',
      _ => 'ڕاستەوخۆ بەسەر ڕێگاکەدا بەردەوام بە',
    };
  }

  Future<void> _buildRouteTo(LatLng target, String title) async {
    setState(() {
      _destination = target;
      _destinationName = title;
      _loadingRoute = true;
    });

    final start =
        _userLocation ?? await _locateUser(moveCamera: false) ?? _akreCenter;
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);

    try {
      final url = Uri.parse(
        'https://router.project-osrm.org/route/v1/$_travelMode/'
        '${start.longitude},${start.latitude};${target.longitude},${target.latitude}'
        '?overview=full&geometries=geojson&steps=true',
      );
      final req = await client.getUrl(url);
      final res = await req.close();

      if (res.statusCode == 200) {
        final raw = await res.transform(utf8.decoder).join();
        final json = jsonDecode(raw) as Map<String, dynamic>;
        final routes = json['routes'] as List?;
        if (routes != null && routes.isNotEmpty) {
          final route = routes.first as Map<String, dynamic>;
          final coords =
              (route['geometry']['coordinates'] as List).cast<List<dynamic>>();
          final points = coords
              .map((c) =>
                  LatLng((c[1] as num).toDouble(), (c[0] as num).toDouble()))
              .toList();

          final distanceMeters = (route['distance'] as num).toDouble();
          final durationSeconds = (route['duration'] as num).toDouble();

          String nextStep = 'بەسەر هێڵە دیاریکراوەکەدا بڕۆ';
          final legs = route['legs'] as List?;
          if (legs != null && legs.isNotEmpty) {
            final steps = (legs.first['steps'] as List?) ?? [];
            if (steps.length > 1) {
              final maneuver = steps[1]['maneuver'] as Map<String, dynamic>?;
              nextStep = _translateManeuver(
                maneuver?['type'] as String?,
                maneuver?['modifier'] as String?,
              );
            } else if (steps.isNotEmpty) {
              final maneuver = steps[0]['maneuver'] as Map<String, dynamic>?;
              nextStep = _translateManeuver(
                maneuver?['type'] as String?,
                maneuver?['modifier'] as String?,
              );
            }
          }

          if (mounted) {
            setState(() {
              _routePoints = points;
              _routeDistanceKm = distanceMeters / 1000.0;
              _routeDurationMin = durationSeconds / 60.0;
              _routeInstruction = nextStep;
              _loadingRoute = false;
            });
            final midLat = (start.latitude + target.latitude) / 2;
            final midLng = (start.longitude + target.longitude) / 2;
            _mapController.move(LatLng(midLat, midLng), 13.8);
          }
          return;
        }
      }
      _applyDirectFallbackRoute(start, target);
    } catch (_) {
      _applyDirectFallbackRoute(start, target);
    } finally {
      client.close();
    }
  }

  void _applyDirectFallbackRoute(LatLng start, LatLng target) {
    final meters = Geolocator.distanceBetween(
      start.latitude,
      start.longitude,
      target.latitude,
      target.longitude,
    );
    final km = meters / 1000.0;
    final speedKmPerMin = _travelMode == 'foot' ? 0.08 : 0.65;
    if (mounted) {
      setState(() {
        _routePoints = [start, target];
        _routeDistanceKm = km;
        _routeDurationMin = (km / speedKmPerMin).clamp(1, 999);
        _routeInstruction = 'ئاڕاستەی ڕاستەوخۆ بەرەو شوێنی مەبەست';
        _loadingRoute = false;
      });
    }
  }

  void _clearRoute() {
    setState(() {
      _destination = null;
      _destinationName = '';
      _routePoints = [];
      _routeDistanceKm = null;
      _routeDurationMin = null;
      _routeInstruction = '';
    });
  }

  Future<void> _openGoogleMaps(double lat, double lng) async {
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
                        final pos = _userLocation ??
                            await _locateUser(moveCamera: false) ??
                            _akreCenter;

                        await FirebaseFirestore.instance
                            .collection('road_alerts')
                            .add({
                          'type': alertType,
                          'note': noteCtrl.text.trim(),
                          'lat': pos.latitude,
                          'lng': pos.longitude,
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
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(
                  color: Colors.grey.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            Text(
              title,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
            if (subtitle.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(subtitle, style: const TextStyle(color: Colors.grey)),
            ],
            const SizedBox(height: 16),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryRed,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: () {
                Navigator.pop(ctx);
                _buildRouteTo(LatLng(lat, lng), title);
              },
              icon: const Icon(Icons.navigation_rounded),
              label: const Text(
                'نیشاندانی ڕێگا لەسەر نەخشە',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: () => _openGoogleMaps(lat, lng),
              icon: const Icon(Icons.map_outlined),
              label: const Text('کردنەوە لە Google Maps'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchBar(bool isDark) {
    final results =
        _showSearchResults ? _filteredSearchResults() : <_SearchPlace>[];

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          decoration: BoxDecoration(
            color: isDark
                ? const Color(0xFF0F172A).withValues(alpha: 0.95)
                : Colors.white.withValues(alpha: 0.97),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isDark
                  ? const Color(0xFF334155)
                  : const Color(0xFFE2E8F0),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.16),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: TextField(
            controller: _searchCtrl,
            focusNode: _searchFocus,
            onChanged: _onSearchChanged,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) {
              final list = _filteredSearchResults();
              if (list.isNotEmpty) _selectSearchPlace(list.first);
            },
            style: const TextStyle(fontSize: 13.5),
            decoration: InputDecoration(
              hintText: 'گەڕان بۆ گەڕەک، نەخۆشخانە یان شوێنێکی ئاکرێ...',
              hintStyle: TextStyle(
                fontSize: 12.5,
                color: isDark ? Colors.white54 : Colors.grey.shade600,
              ),
              prefixIcon: const Icon(
                Icons.search_rounded,
                color: AppTheme.primaryRed,
                size: 21,
              ),
              suffixIcon: _searchingOnline
                  ? const Padding(
                      padding: EdgeInsets.all(12),
                      child: SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  : (_searchCtrl.text.isNotEmpty || _showSearchResults)
                      ? IconButton(
                          icon: const Icon(Icons.close_rounded, size: 19),
                          onPressed: () {
                            _searchCtrl.clear();
                            _searchFocus.unfocus();
                            setState(() {
                              _showSearchResults = false;
                              _onlineResults = [];
                            });
                          },
                        )
                      : null,
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 13,
              ),
            ),
          ),
        ),
        if (_showSearchResults && results.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(top: 6),
            constraints: const BoxConstraints(maxHeight: 240),
            decoration: BoxDecoration(
              color: isDark
                  ? const Color(0xFF0F172A).withValues(alpha: 0.97)
                  : Colors.white.withValues(alpha: 0.98),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isDark
                    ? const Color(0xFF334155)
                    : const Color(0xFFE2E8F0),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.22),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: ListView.separated(
              shrinkWrap: true,
              padding: const EdgeInsets.symmetric(vertical: 4),
              itemCount: results.length,
              separatorBuilder: (_, __) => Divider(
                height: 1,
                color: isDark
                    ? const Color(0xFF1E293B)
                    : const Color(0xFFF1F5F9),
              ),
              itemBuilder: (context, index) {
                final place = results[index];
                return ListTile(
                  dense: true,
                  visualDensity: VisualDensity.compact,
                  leading: Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: place.color.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(place.icon, color: place.color, size: 18),
                  ),
                  title: Text(
                    place.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                  subtitle: Text(
                    place.subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11, color: Colors.grey),
                  ),
                  trailing: const Icon(
                    Icons.navigation_rounded,
                    size: 18,
                    color: AppTheme.accentBlue,
                  ),
                  onTap: () => _selectSearchPlace(place),
                );
              },
            ),
          ),
      ],
    );
  }

  Widget _buildMarkerBadge({
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 2.5),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.45),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Icon(icon, color: Colors.white, size: 20),
      ),
    );
  }

  Widget _buildFilterChip(String id, String label, IconData icon, Color color) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final selected = _activeFilter == id;
    return GestureDetector(
      onTap: () => setState(() => _activeFilter = id),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(left: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? color
              : (isDark
                  ? const Color(0xFF1E293B).withValues(alpha: 0.92)
                  : Colors.white.withValues(alpha: 0.95)),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected
                ? color
                : (isDark
                    ? const Color(0xFF334155)
                    : const Color(0xFFE2E8F0)),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.12),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: selected ? Colors.white : color),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: selected ? Colors.white : null,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMapActionButton({
    required IconData icon,
    required Color color,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: isDark
            ? const Color(0xFF1E293B).withValues(alpha: 0.94)
            : Colors.white.withValues(alpha: 0.96),
        shape: const CircleBorder(),
        elevation: 5,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: isDark
                    ? const Color(0xFF334155)
                    : const Color(0xFFE2E8F0),
              ),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
        ),
      ),
    );
  }

  Widget _buildRouteCard() {
    if (_destination == null) return const SizedBox.shrink();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final distanceText = _routeDistanceKm == null
        ? '...'
        : (_routeDistanceKm! < 1
            ? '${(_routeDistanceKm! * 1000).round()} مەتر'
            : '${_routeDistanceKm!.toStringAsFixed(1)} کم');

    final timeText = _routeDurationMin == null
        ? '...'
        : '${_routeDurationMin!.ceil()} خولەک';

    return Positioned(
      left: 14,
      right: 14,
      bottom: 14,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF0F172A) : Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.28),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryRed.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.navigation_rounded,
                    color: AppTheme.primaryRed,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _destinationName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _loadingRoute
                            ? 'دۆزینەوەی باشترین ڕێگا...'
                            : _routeInstruction,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: Colors.green.shade500,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded, size: 20),
                  onPressed: _clearRoute,
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                _metricPill(Icons.timer_outlined, timeText, AppTheme.primaryRed),
                const SizedBox(width: 8),
                _metricPill(
                    Icons.route_rounded, distanceText, AppTheme.accentBlue),
                const Spacer(),
                _modeToggleButton('driving', Icons.directions_car_rounded),
                const SizedBox(width: 6),
                _modeToggleButton('foot', Icons.directions_walk_rounded),
                const SizedBox(width: 6),
                InkWell(
                  onTap: () => _openGoogleMaps(
                    _destination!.latitude,
                    _destination!.longitude,
                  ),
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryRed,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.open_in_new_rounded,
                      color: Colors.white,
                      size: 16,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _metricPill(IconData icon, String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 5),
          Text(
            text,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _modeToggleButton(String mode, IconData icon) {
    final selected = _travelMode == mode;
    return InkWell(
      onTap: () {
        if (_travelMode == mode || _destination == null) return;
        setState(() => _travelMode = mode);
        _buildRouteTo(_destination!, _destinationName);
      },
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.all(7),
        decoration: BoxDecoration(
          color: selected
              ? AppTheme.accentBlue.withValues(alpha: 0.18)
              : Colors.grey.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? AppTheme.accentBlue : Colors.transparent,
          ),
        ),
        child: Icon(
          icon,
          size: 17,
          color: selected ? AppTheme.accentBlue : Colors.grey,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final mapStyle = _effectiveStyle(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('road_alerts')
            .where('createdAt', isGreaterThan: _threeHoursAgo)
            .snapshots(),
        builder: (context, roadSnap) {
          return StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('pharmacies')
                .where('isOnDuty', isEqualTo: true)
                .snapshots(),
            builder: (context, phSnap) {
              final markers = <Marker>[];
              final pharmacySearchList = <_SearchPlace>[];

              // شوێنی ئێستای بەکارهێنەر
              if (_userLocation != null) {
                markers.add(
                  Marker(
                    point: _userLocation!,
                    width: 28,
                    height: 28,
                    child: Container(
                      decoration: BoxDecoration(
                        color: AppTheme.accentBlue,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 3),
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.accentBlue.withValues(alpha: 0.6),
                            blurRadius: 12,
                            spreadRadius: 3,
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }

              // نەخۆشخانەی گوڵان
              if (_activeFilter == 'all' || _activeFilter == 'hospital') {
                markers.add(
                  Marker(
                    point: const LatLng(36.7438, 43.8892),
                    width: 44,
                    height: 44,
                    child: _buildMarkerBadge(
                      icon: Icons.local_hospital_rounded,
                      color: AppTheme.primaryRed,
                      onTap: () => _showMarkerInfo(
                        'نەخۆشخانەی فریاکەوتنی گوڵان - ئاکرێ',
                        'فریاکەوتنی ٢٤ کاتژمێری (١٢٢)',
                        36.7438,
                        43.8892,
                      ),
                    ),
                  ),
                );
              }

              // دەرمانخانە ئێشکگرەکان
              for (final doc in phSnap.data?.docs ?? []) {
                final d = doc.data() as Map<String, dynamic>;
                final lat = (d['lat'] as num?)?.toDouble();
                final lng = (d['lng'] as num?)?.toDouble();
                if (lat != null && lng != null) {
                  final name = 'دەرمانخانەی ${d['name'] ?? ''}';
                  final area = '${d['area'] ?? 'ئاکرێ'}';
                  pharmacySearchList.add(
                    _SearchPlace(
                      name: name,
                      subtitle: 'دەرمانخانەی ئێشکگر • $area',
                      point: LatLng(lat, lng),
                      icon: Icons.local_pharmacy_rounded,
                      color: Colors.green.shade700,
                    ),
                  );
                  if (_activeFilter == 'all' || _activeFilter == 'pharmacy') {
                    markers.add(
                      Marker(
                        point: LatLng(lat, lng),
                        width: 42,
                        height: 42,
                        child: _buildMarkerBadge(
                          icon: Icons.local_pharmacy_rounded,
                          color: Colors.green.shade700,
                          onTap: () => _showMarkerInfo(
                            'دەرمانخانەی ئێشکگر: ${d['name'] ?? ''}',
                            '${d['area'] ?? ''} • ${d['phone'] ?? ''}',
                            lat,
                            lng,
                          ),
                        ),
                      ),
                    );
                  }
                }
              }
              _dynamicPharmacies = pharmacySearchList;

              // هۆشدارییەکانی شۆفێران (٣ کاتژمێری دوایی)
              if (_activeFilter == 'all' || _activeFilter == 'alert') {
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
                        child: _buildMarkerBadge(
                          icon: Icons.warning_rounded,
                          color: Colors.orange.shade800,
                          onTap: () => _showMarkerInfo(
                            '⚠️ ${d['type'] ?? 'هۆشداریی ڕێگا'}',
                            '${d['note'] ?? ''}',
                            lat,
                            lng,
                          ),
                        ),
                      ),
                    );
                  }
                }
              }

              // خاڵی شوێنی مەبەستی دیاریکراو
              if (_destination != null) {
                markers.add(
                  Marker(
                    point: _destination!,
                    width: 48,
                    height: 48,
                    child: const Icon(
                      Icons.location_on_rounded,
                      color: AppTheme.primaryRed,
                      size: 44,
                    ),
                  ),
                );
              }

              return Stack(
                children: [
                  FlutterMap(
                    mapController: _mapController,
                    options: MapOptions(
                      initialCenter: _akreCenter,
                      initialZoom: 13.8,
                      onTap: (_, point) {
                        if (_showSearchResults) {
                          _searchFocus.unfocus();
                          setState(() => _showSearchResults = false);
                          return;
                        }
                        _buildRouteTo(point, 'شوێنی دیاریکراو لەسەر نەخشە');
                      },
                    ),
                    children: [
                      TileLayer(
                        urlTemplate: _tileUrl(mapStyle),
                        userAgentPackageName: 'com.akre.hawarhatin_akre',
                        tileBuilder: mapStyle == _MapStyle.dark
                            ? (context, tileWidget, tile) => ColorFiltered(
                                  colorFilter:
                                      const ColorFilter.matrix(<double>[
                                    -0.9, 0, 0, 0, 235,
                                    0, -0.9, 0, 0, 238,
                                    0, 0, -0.85, 0, 245,
                                    0, 0, 0, 1, 0,
                                  ]),
                                  child: tileWidget,
                                )
                            : null,
                      ),
                      if (_routePoints.isNotEmpty)
                        PolylineLayer(
                          polylines: [
                            Polyline(
                              points: _routePoints,
                              strokeWidth: 9,
                              color: AppTheme.accentBlue.withValues(alpha: 0.28),
                            ),
                            Polyline(
                              points: _routePoints,
                              strokeWidth: 4.5,
                              color: AppTheme.accentBlue,
                            ),
                          ],
                        ),
                      MarkerLayer(markers: markers),
                    ],
                  ),

                  // بۆکسی گەڕان + فلتەری خێرای سەرەوە
                  Positioned(
                    top: 12,
                    left: 12,
                    right: 12,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildSearchBar(isDark),
                        if (!_showSearchResults) ...[
                          const SizedBox(height: 8),
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                _buildFilterChip(
                                  'all',
                                  'هەمووی',
                                  Icons.layers_rounded,
                                  AppTheme.primaryRed,
                                ),
                                _buildFilterChip(
                                  'hospital',
                                  'نەخۆشخانە',
                                  Icons.local_hospital_rounded,
                                  AppTheme.primaryRed,
                                ),
                                _buildFilterChip(
                                  'pharmacy',
                                  'دەرمانخانە',
                                  Icons.local_pharmacy_rounded,
                                  Colors.green.shade700,
                                ),
                                _buildFilterChip(
                                  'alert',
                                  'هۆشداری',
                                  Icons.warning_rounded,
                                  Colors.orange.shade800,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                  // دوگمەکانی لای ڕاست (شوێنی من، ستایلی نەخشە، هۆشداریی ڕێگا)
                  Positioned(
                    right: 14,
                    bottom: _destination == null ? 20 : 148,
                    child: Column(
                      children: [
                        _buildMapActionButton(
                          icon: _locating
                              ? Icons.hourglass_top_rounded
                              : Icons.my_location_rounded,
                          color: AppTheme.accentBlue,
                          tooltip: 'شوێنی ئێستام',
                          onTap: () => _locateUser(moveCamera: true),
                        ),
                        const SizedBox(height: 10),
                        _buildMapActionButton(
                          icon: mapStyle == _MapStyle.satellite
                              ? Icons.satellite_alt_rounded
                              : (mapStyle == _MapStyle.dark
                                  ? Icons.dark_mode_rounded
                                  : Icons.map_rounded),
                          color: AppTheme.primaryRed,
                          tooltip: 'گۆڕینی شێوەی نەخشە',
                          onTap: () => _cycleMapStyle(context),
                        ),
                        const SizedBox(height: 10),
                        _buildMapActionButton(
                          icon: Icons.warning_amber_rounded,
                          color: Colors.orange.shade800,
                          tooltip: 'زیادکردنی هۆشداریی ڕێگا',
                          onTap: _openAddRoadAlertSheet,
                        ),
                      ],
                    ),
                  ),

                  // کارتی زانیاری و ڕێنمایی ڕێگا
                  _buildRouteCard(),
                ],
              );
            },
          );
        },
      ),
    );
  }
}