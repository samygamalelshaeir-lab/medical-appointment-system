import 'package:flutter_test/flutter_test.dart';
import 'package:medical_appointment_system/utils/queue_status.dart';

void main() {
  test('a patient with no number has nothing to show', () {
    final status = queueStatusFor(position: 0, serving: 0, averageMinutes: 15);
    expect(status.isNumbered, isFalse);
    expect(status.ahead, 0);
    expect(status.wait, isNull);
  });

  test('before the clinic starts, the place stands but no time is promised', () {
    final status = queueStatusFor(position: 4, serving: 0, averageMinutes: 15);
    expect(status.started, isFalse);
    expect(status.ahead, 3);
    expect(status.wait, isNull);
  });

  test('once the clinic starts, the wait is those ahead times the visit', () {
    final status = queueStatusFor(position: 4, serving: 1, averageMinutes: 20);
    expect(status.ahead, 2);
    expect(status.wait, const Duration(minutes: 40));
  });

  test('the patient being seen is on their turn, with no wait left', () {
    final status = queueStatusFor(position: 4, serving: 4, averageMinutes: 20);
    expect(status.isTurn, isTrue);
    expect(status.ahead, 0);
    expect(status.wait, isNull);
  });

  test('a place the clinic has moved past is marked, not counted as waiting', () {
    final status = queueStatusFor(position: 4, serving: 6, averageMinutes: 20);
    expect(status.passed, isTrue);
    expect(status.ahead, 0);
    expect(status.wait, isNull);
  });

  test('a missing average falls back to fifteen minutes', () {
    final status = queueStatusFor(position: 3, serving: 1, averageMinutes: 0);
    expect(status.averageMinutes, 15);
    expect(status.wait, const Duration(minutes: 15));
  });

  test('the first patient of the day is on their turn when the clinic starts', () {
    final status = queueStatusFor(position: 1, serving: 1, averageMinutes: 15);
    expect(status.isTurn, isTrue);
  });
}
