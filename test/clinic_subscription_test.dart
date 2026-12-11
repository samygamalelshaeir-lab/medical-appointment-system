import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medical_appointment_system/models/clinic_model.dart';
import 'package:medical_appointment_system/utils/constants.dart';
import 'package:medical_appointment_system/utils/subscription.dart';
import 'package:medical_appointment_system/utils/whatsapp.dart';

void main() {
  // One fixed moment, so nothing here depends on when the tests run.
  final now = DateTime(2026, 12, 11, 9);

  group('a clinic with no end date', () {
    test('reads as unset and stays open', () {
      expect(
        ClinicSubscription.stateOf(now: now, end: null),
        SubscriptionState.notSet,
      );
      expect(ClinicSubscription.isOpen(now: now, end: null), isTrue);
    });
  });

  group('one paid month', () {
    test('ends 30 days after the day it is switched on', () {
      final end = ClinicSubscription.endsAtFor(now);
      expect(end, DateTime(2027, 1, 10, 9));
      expect(ClinicSubscription.isOpen(now: now, end: end), isTrue);
    });

    test('counts down in whole days', () {
      expect(
        ClinicSubscription.daysLeft(now: now, end: now.add(const Duration(days: 30))),
        30,
      );
      expect(
        ClinicSubscription.daysLeft(now: now, end: now.add(const Duration(days: 1))),
        1,
      );
      // An hour left is still a day the clinic can work.
      expect(
        ClinicSubscription.daysLeft(now: now, end: now.add(const Duration(hours: 1))),
        1,
      );
    });

    test('never counts below zero', () {
      expect(
        ClinicSubscription.daysLeft(now: now, end: now.subtract(const Duration(days: 5))),
        0,
      );
    });
  });

  group('the day the month ends', () {
    test('the last seven days warn, earlier days do not', () {
      expect(
        ClinicSubscription.stateOf(now: now, end: now.add(const Duration(days: 8))),
        SubscriptionState.active,
      );
      expect(
        ClinicSubscription.stateOf(now: now, end: now.add(const Duration(days: 7))),
        SubscriptionState.endingSoon,
      );
      expect(
        ClinicSubscription.stateOf(now: now, end: now.add(const Duration(seconds: 1))),
        SubscriptionState.endingSoon,
      );
    });

    test('the moment it is reached, booking stops', () {
      expect(
        ClinicSubscription.stateOf(now: now, end: now),
        SubscriptionState.ended,
      );
      expect(
        ClinicSubscription.stateOf(now: now, end: now.subtract(const Duration(seconds: 1))),
        SubscriptionState.ended,
      );
      expect(
        ClinicSubscription.isOpen(now: now, end: now.subtract(const Duration(days: 1))),
        isFalse,
      );
    });

    test('a warning is not a block', () {
      expect(
        ClinicSubscription.isOpen(now: now, end: now.add(const Duration(days: 2))),
        isTrue,
      );
    });
  });

  group('renewing', () {
    test('a clinic that still has days keeps them', () {
      final end = now.add(const Duration(days: 5));
      final renewed = ClinicSubscription.renewalEnd(now: now, currentEnd: end);
      expect(renewed, end.add(const Duration(days: 30)));
    });

    test('a clinic that ran out starts again from today', () {
      final end = now.subtract(const Duration(days: 20));
      final renewed = ClinicSubscription.renewalEnd(now: now, currentEnd: end);
      expect(renewed, now.add(const Duration(days: 30)));
    });

    test('a clinic that never had a date starts from today', () {
      final renewed = ClinicSubscription.renewalEnd(now: now, currentEnd: null);
      expect(renewed, now.add(const Duration(days: 30)));
    });
  });

  group('the number the banner offers', () {
    test('is one WhatsApp can open, whenever it is set', () {
      if (AppConstants.supportPhone.isEmpty) return;
      expect(
        WhatsAppConfirmation.normalise(AppConstants.supportPhone),
        isNotNull,
      );
    });
  });

  group('a clinic document', () {
    test('reads its end date from Firestore', () {
      final end = DateTime(2027, 1, 10, 9);
      final clinic = ClinicModel.fromMap('c1', {
        'name': 'Clinic',
        'active': true,
        'subscriptionEndsAt': Timestamp.fromDate(end),
        'subscriptionStartedAt': Timestamp.fromDate(now),
      });
      expect(clinic.subscriptionEndsAt, end);
      expect(clinic.subscriptionStartedAt, now);
      expect(clinic.isOpenAt(now), isTrue);
      expect(clinic.isOpenAt(end.add(const Duration(days: 1))), isFalse);
      expect(clinic.daysLeftAt(now), 30);
    });

    test('a document with no end date is open', () {
      final clinic = ClinicModel.fromMap('c1', {'name': 'Clinic'});
      expect(clinic.subscriptionEndsAt, isNull);
      expect(clinic.isOpenAt(now), isTrue);
      expect(clinic.subscriptionStateAt(now), SubscriptionState.notSet);
    });

    test('saving a clinic never writes the subscription back', () {
      final clinic = ClinicModel.fromMap('c1', {
        'name': 'Clinic',
        'subscriptionEndsAt': Timestamp.fromDate(DateTime(2027, 1, 10)),
      });
      expect(clinic.toMap().containsKey('subscriptionEndsAt'), isFalse);
      expect(clinic.toMap().containsKey('subscriptionStartedAt'), isFalse);
    });
  });
}
