import 'package:flutter_test/flutter_test.dart';
import 'package:medical_appointment_system/utils/booking_mode.dart';
import 'package:medical_appointment_system/utils/constants.dart';

void main() {
  group('which mode a booking starts on', () {
    test('a clinic slot starts as a clinic visit', () {
      expect(
        BookingMode.defaultForSlot(slotIsOnline: false),
        VisitMode.clinic,
      );
    });

    test('an online slot starts as an online consultation', () {
      expect(
        BookingMode.defaultForSlot(slotIsOnline: true),
        VisitMode.online,
      );
    });
  });

  group('who may switch the mode', () {
    test('the patient may switch a clinic slot to online', () {
      expect(BookingMode.canChoose(slotIsOnline: false), isTrue);
    });

    test('an online slot is fixed, because the doctor booked no room', () {
      expect(BookingMode.canChoose(slotIsOnline: true), isFalse);
    });
  });

  group('payment methods', () {
    test('a clinic visit offers cash at the clinic and Vodafone Cash', () {
      expect(
        BookingMode.paymentMethods(VisitMode.clinic),
        [
          AppConstants.paymentVodafoneCash,
          AppConstants.paymentCashAtClinic,
        ],
      );
    });

    test('an online consultation offers Vodafone Cash only', () {
      expect(
        BookingMode.paymentMethods(VisitMode.online),
        [AppConstants.paymentVodafoneCash],
      );
    });

    test('cash chosen for a clinic visit is dropped when the mode turns online',
        () {
      expect(
        BookingMode.paymentMethod(
          VisitMode.online,
          AppConstants.paymentCashAtClinic,
        ),
        AppConstants.paymentVodafoneCash,
      );
    });

    test('a method the mode allows is kept', () {
      expect(
        BookingMode.paymentMethod(
          VisitMode.clinic,
          AppConstants.paymentCashAtClinic,
        ),
        AppConstants.paymentCashAtClinic,
      );
    });
  });

  group('the appointment record', () {
    test('an online consultation needs a video room link', () {
      expect(BookingMode.needsMeetingLink(VisitMode.online), isTrue);
    });

    test('a clinic visit carries no video room link', () {
      expect(BookingMode.needsMeetingLink(VisitMode.clinic), isFalse);
    });
  });
}
