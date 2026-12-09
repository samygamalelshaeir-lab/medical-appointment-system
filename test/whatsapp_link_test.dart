import 'package:flutter_test/flutter_test.dart';
import 'package:medical_appointment_system/utils/whatsapp.dart';

void main() {
  group('WhatsApp number', () {
    test('turns the numbers a patient types into the international form', () {
      expect(WhatsAppConfirmation.normalise('01012345678'), '201012345678');
      expect(WhatsAppConfirmation.normalise('+20 101 234 5678'), '201012345678');
      expect(WhatsAppConfirmation.normalise('0020 101 234 5678'), '201012345678');
      expect(WhatsAppConfirmation.normalise('201012345678'), '201012345678');
      expect(WhatsAppConfirmation.normalise('1012345678'), '201012345678');
      expect(WhatsAppConfirmation.normalise('010 1234 5678'), '201012345678');
    });

    test('gives nothing back for a number it cannot use', () {
      expect(WhatsAppConfirmation.normalise(null), isNull);
      expect(WhatsAppConfirmation.normalise(''), isNull);
      expect(WhatsAppConfirmation.normalise('no number'), isNull);
      expect(WhatsAppConfirmation.normalise('010000000000001'), isNull);
      expect(WhatsAppConfirmation.normalise('12345'), isNull);
    });
  });

  group('WhatsApp confirmation', () {
    final when = DateTime(2026, 12, 10, 11, 30);

    test('carries the number and the Arabic message', () {
      final uri = WhatsAppConfirmation.link(
        phone: '01012345678',
        doctorName: 'أحمد سالم',
        when: when,
        position: 2,
        fee: 600,
      );

      expect(uri, isNotNull);
      expect(uri!.host, 'wa.me');
      expect(uri.path, '/201012345678');

      final text = uri.queryParameters['text']!;
      expect(text, contains('تأكيد موعد'));
      expect(text, contains('د. أحمد سالم'));
      expect(text, contains('الخميس'));
      expect(text, contains('10 ديسمبر 2026'));
      expect(text, contains('11:30 ص'));
      expect(text, contains('دورك: 2'));
      expect(text, contains('600 جنيه'));
    });

    test('leaves out the turn and the fee when they are not known yet', () {
      final uri = WhatsAppConfirmation.link(
        phone: '01012345678',
        doctorName: 'أحمد سالم',
        when: when,
      );

      final text = uri!.queryParameters['text']!;
      expect(text, isNot(contains('دورك')));
      expect(text, isNot(contains('الرسوم')));
    });

    test('has no link at all when the patient left no usable number', () {
      expect(
        WhatsAppConfirmation.link(
          phone: '',
          doctorName: 'أحمد سالم',
          when: when,
        ),
        isNull,
      );
    });
  });
}
