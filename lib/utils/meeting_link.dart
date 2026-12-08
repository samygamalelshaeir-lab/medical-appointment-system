import 'dart:math';

/// Builds a room link for an online consultation.
///
/// The room is a plain browser link on the public Jitsi Meet server, so the
/// patient and the doctor join from the browser with nothing to install and no
/// account. The room name is random and unguessable; a production build would
/// use a provider that requires the doctor to admit each patient.
String newMeetingLink() {
  const alphabet = 'abcdefghijklmnopqrstuvwxyz0123456789';
  final random = Random.secure();
  final token = List.generate(
    12,
    (_) => alphabet[random.nextInt(alphabet.length)],
  ).join();
  return 'https://meet.jit.si/medapp-$token';
}
