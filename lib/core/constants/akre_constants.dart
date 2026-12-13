import 'package:flutter/material.dart';

class EmergencyContact {
  final String id;
  final String titleKey;
  final String phone;
  final IconData icon;
  final Color color;

  const EmergencyContact({
    required this.id,
    required this.titleKey,
    required this.phone,
    required this.icon,
    required this.color,
  });
}

class AkreConstants {
  // کۆئۆردیناتی سەنتەری شاری ئاکرێ
  static const double akreLat = 36.7414;
  static const double akreLng = 43.8933;

  static const List<String> akreAreas = [
    'سەنتەری ئاکرێ',
    'بجیل',
    'گردەسێن',
    'دینارتە',
    'ڕۆڤیا',
    'بەردەڕەش',
  ];

  static const List<String> bloodGroups = [
    'O-', 'O+', 'A-', 'A+', 'B-', 'B+', 'AB-', 'AB+',
  ];

  // کام گرووپانە دەتوانن خوێن بدەن بە گرووپی داواکراو
  static const Map<String, List<String>> compatibleDonors = {
    'O-': ['O-'],
    'O+': ['O-', 'O+'],
    'A-': ['O-', 'A-'],
    'A+': ['O-', 'O+', 'A-', 'A+'],
    'B-': ['O-', 'B-'],
    'B+': ['O-', 'O+', 'B-', 'B+'],
    'AB-': ['O-', 'A-', 'B-', 'AB-'],
    'AB+': ['O-', 'O+', 'A-', 'A+', 'B-', 'B+', 'AB-', 'AB+'],
  };

  static const List<EmergencyContact> emergencyServices = [
    EmergencyContact(
      id: 'ambulance',
      titleKey: 'ambulance',
      phone: '122',
      icon: Icons.medical_services_rounded,
      color: Color(0xFFD32F2F),
    ),
    EmergencyContact(
      id: 'police',
      titleKey: 'police',
      phone: '104',
      icon: Icons.local_police_rounded,
      color: Color(0xFF1565C0),
    ),
    EmergencyContact(
      id: 'fire',
      titleKey: 'fire_dept',
      phone: '115',
      icon: Icons.local_fire_department_rounded,
      color: Color(0xFFE65100),
    ),
    EmergencyContact(
      id: 'traffic',
      titleKey: 'traffic',
      phone: '188',
      icon: Icons.directions_car_rounded,
      color: Color(0xFF2E7D32),
    ),
  ];
}