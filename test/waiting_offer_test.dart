import 'package:flutter_test/flutter_test.dart';
import 'package:medical_appointment_system/models/waiting_entry_model.dart';
import 'package:medical_appointment_system/utils/waiting_offer.dart';

void main() {
  final now = DateTime(2026, 12, 10, 9);

  WaitingEntryModel entry({
    String status = 'offered',
    DateTime? offeredAt,
    DateTime? offerExpiresAt,
  }) {
    return WaitingEntryModel(
      id: 'w1',
      doctorId: 'd1',
      doctorName: 'Dr Window',
      patientId: 'p1',
      patientName: 'Window Patient',
      status: status,
      offeredAt: offeredAt,
      offerExpiresAt: offerExpiresAt,
    );
  }

  group('how long an offer stays open', () {
    test('a slot later today gives the full reply time', () {
      expect(
        WaitingOffer.expiryFor(
          now: now,
          slotStart: now.add(const Duration(hours: 3)),
        ),
        now.add(const Duration(minutes: 30)),
      );
    });

    test('a slot one hour away still gives the full reply time', () {
      expect(
        WaitingOffer.expiryFor(
          now: now,
          slotStart: now.add(const Duration(hours: 1)),
        ),
        now.add(const Duration(minutes: 30)),
      );
    });

    test('a slot sooner than that stops the offer before the appointment', () {
      expect(
        WaitingOffer.expiryFor(
          now: now,
          slotStart: now.add(const Duration(minutes: 20)),
        ),
        now.add(const Duration(minutes: 5)),
      );
    });

    test('a slot starting too soon is not offered at all', () {
      expect(
        WaitingOffer.expiryFor(
          now: now,
          slotStart: now.add(const Duration(minutes: 10)),
        ),
        isNull,
      );
      expect(
        WaitingOffer.expiryFor(
          now: now,
          slotStart: now.subtract(const Duration(minutes: 5)),
        ),
        isNull,
      );
    });
  });

  group('reading an offer back', () {
    test('the stored deadline is the one that counts', () {
      final deadline = now.add(const Duration(minutes: 12));
      expect(
        WaitingOffer.deadlineOf(
          entry(offeredAt: now, offerExpiresAt: deadline),
        ),
        deadline,
      );
    });

    test('an offer stored without a deadline counts from when it was made', () {
      expect(
        WaitingOffer.deadlineOf(entry(offeredAt: now)),
        now.add(const Duration(minutes: 30)),
      );
    });

    test('an offer with no deadline and no start has no deadline', () {
      expect(WaitingOffer.deadlineOf(entry()), isNull);
    });
  });

  group('when an offer has run out', () {
    test('an offer inside its window is open', () {
      final offered = entry(
        offeredAt: now,
        offerExpiresAt: now.add(const Duration(minutes: 5)),
      );
      expect(WaitingOffer.isOpen(offered, now), isTrue);
      expect(WaitingOffer.hasLapsed(offered, now), isFalse);
    });

    test('an offer past its deadline has lapsed', () {
      final offered = entry(
        offeredAt: now,
        offerExpiresAt: now.subtract(const Duration(minutes: 1)),
      );
      expect(WaitingOffer.isOpen(offered, now), isFalse);
      expect(WaitingOffer.hasLapsed(offered, now), isTrue);
    });

    test('an offer with no deadline at all has lapsed', () {
      expect(WaitingOffer.hasLapsed(entry(), now), isTrue);
    });

    test('a patient who is still waiting holds no offer', () {
      final waiting = entry(
        status: 'waiting',
        offeredAt: now,
        offerExpiresAt: now.add(const Duration(minutes: 5)),
      );
      expect(WaitingOffer.isOpen(waiting, now), isFalse);
      expect(WaitingOffer.hasLapsed(waiting, now), isFalse);
    });
  });
}
