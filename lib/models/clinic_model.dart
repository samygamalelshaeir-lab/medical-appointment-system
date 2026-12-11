import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../utils/subscription.dart';

/// One service a clinic offers, with its price in EGP.
class ClinicServiceItem {
  final String name;
  final String nameAr;
  final double price;

  const ClinicServiceItem({
    required this.name,
    this.nameAr = '',
    this.price = 0,
  });

  factory ClinicServiceItem.fromMap(Map<String, dynamic> map) {
    return ClinicServiceItem(
      name: map['name'] as String? ?? '',
      nameAr: map['nameAr'] as String? ?? '',
      price: (map['price'] as num?)?.toDouble() ?? 0,
    );
  }

  /// The fields a clinic edit writes. The subscription is deliberately absent:
  /// it is set, extended and stopped by the owner from the admin screen only,
  /// so saving a clinic can never move its end date by accident.
  Map<String, dynamic> toMap() => {
        'name': name,
        'nameAr': nameAr,
        'price': price,
      };

  /// The service name in the language the app is showing.
  String label(bool arabic) =>
      arabic && nameAr.trim().isNotEmpty ? nameAr : name;
}

/// A clinic that runs its own branded entry into the app.
///
/// Everything a clinic needs lives in one document: the branding (name and
/// logo), the contact details, the services with their prices and the flag
/// that turns the clinic's link on or off. Doctors point at a clinic with
/// their `clinicId`, so a clinic's page lists exactly its own doctors.
class ClinicModel {
  final String id;
  final String name;
  final String nameAr;
  final String specialty;
  final String address;
  final String phone;
  final String hours;

  /// The logo as a base64 PNG. Kept inside the document so a clinic needs no
  /// other service to have its branding.
  final String logo;
  final List<ClinicServiceItem> services;
  final bool active;

  /// How many urgent visits the clinic takes in one day.
  final int urgentSlotsPerDay;

  /// The day the clinic's paid month ends, or null on a clinic created before
  /// subscriptions existed. Only the app owner writes it, and only through the
  /// admin screen; the security rules refuse the field from anyone else.
  final DateTime? subscriptionEndsAt;

  /// The day the current paid month started.
  final DateTime? subscriptionStartedAt;

  const ClinicModel({
    required this.id,
    required this.name,
    this.nameAr = '',
    this.specialty = 'General Medicine',
    this.address = '',
    this.phone = '',
    this.hours = '',
    this.logo = '',
    this.services = const [],
    this.active = true,
    this.urgentSlotsPerDay = 2,
    this.subscriptionEndsAt,
    this.subscriptionStartedAt,
  });

  factory ClinicModel.fromMap(String id, Map<String, dynamic> map) {
    final rawServices = map['services'];
    final services = <ClinicServiceItem>[];
    if (rawServices is List) {
      for (final entry in rawServices) {
        if (entry is Map) {
          services.add(
            ClinicServiceItem.fromMap(Map<String, dynamic>.from(entry)),
          );
        }
      }
    }
    return ClinicModel(
      id: id,
      name: map['name'] as String? ?? '',
      nameAr: map['nameAr'] as String? ?? '',
      specialty: map['specialty'] as String? ?? 'General Medicine',
      address: map['address'] as String? ?? '',
      phone: map['phone'] as String? ?? '',
      hours: map['hours'] as String? ?? '',
      logo: map['logo'] as String? ?? '',
      services: services,
      active: map['active'] as bool? ?? true,
      urgentSlotsPerDay: (map['urgentSlotsPerDay'] as num?)?.toInt() ?? 2,
      subscriptionEndsAt: _toDate(map['subscriptionEndsAt']),
      subscriptionStartedAt: _toDate(map['subscriptionStartedAt']),
    );
  }

  Map<String, dynamic> toMap() => {
        'name': name,
        'nameAr': nameAr,
        'specialty': specialty,
        'address': address,
        'phone': phone,
        'hours': hours,
        'logo': logo,
        'services': services.map((service) => service.toMap()).toList(),
        'active': active,
        'urgentSlotsPerDay': urgentSlotsPerDay,
      };

  /// The clinic name in the language the app is showing.
  String displayName(bool arabic) =>
      arabic && nameAr.trim().isNotEmpty ? nameAr : name;

  /// Where the clinic's subscription stands at [now].
  SubscriptionState subscriptionStateAt(DateTime now) =>
      ClinicSubscription.stateOf(now: now, end: subscriptionEndsAt);

  /// True while patients can still book with this clinic.
  bool isOpenAt(DateTime now) =>
      ClinicSubscription.isOpen(now: now, end: subscriptionEndsAt);

  /// Whole days of paid time left at [now], never negative.
  int daysLeftAt(DateTime now) {
    final end = subscriptionEndsAt;
    if (end == null) return 0;
    return ClinicSubscription.daysLeft(now: now, end: end);
  }

  static DateTime? _toDate(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }

  /// The logo bytes, or null when there is no logo or it cannot be read.
  Uint8List? get logoBytes {
    if (logo.isEmpty) return null;
    try {
      return base64Decode(logo);
    } catch (_) {
      return null;
    }
  }
}
