import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../l10n/gen/app_localizations.dart';

/// The failures the app knows how to explain to the user.
///
/// Services throw an [AppError] instead of a message, so the text can be shown
/// in the language the user is reading.
enum AppErrorKind {
  network,
  tooManyAttempts,
  invalidEmailAddress,
  userDisabled,
  wrongCredentials,
  emailInUse,
  weakPassword,
  permissionDenied,
  unreachable,
  timeout,
  notFound,
  needsIndex,
  aborted,
  authFailed,
  registrationFailed,
  slotMissing,
  slotUnavailable,
  appointmentMissing,
  slotBooked,
  endBeforeStart,
  slotInPast,
  slotOverlaps,
  cancelFirst,
  alreadyWaiting,
  offerExpired,
  subscriptionEnded,
  generic,
}

class AppError implements Exception {
  final AppErrorKind kind;

  const AppError(this.kind);

  @override
  String toString() => 'AppError(${kind.name})';
}

/// Converts any thrown object into a short message that is safe to show to the
/// user, in their language: no stack traces, no raw `[cloud_firestore/...]`
/// prefixes.
String friendlyError(Object error, AppLocalizations l) {
  if (error is AppError) {
    return _message(error.kind, l);
  }
  if (error is FirebaseAuthException) {
    return _message(_authKind(error.code), l);
  }
  if (error is FirebaseException) {
    return _message(_firestoreKind(error.code), l);
  }
  return l.errGeneric;
}

String _message(AppErrorKind kind, AppLocalizations l) {
  switch (kind) {
    case AppErrorKind.network:
      return l.errNetwork;
    case AppErrorKind.tooManyAttempts:
      return l.errTooMany;
    case AppErrorKind.invalidEmailAddress:
      return l.errInvalidEmail;
    case AppErrorKind.userDisabled:
      return l.errUserDisabled;
    case AppErrorKind.wrongCredentials:
      return l.errWrongCredentials;
    case AppErrorKind.emailInUse:
      return l.errEmailInUse;
    case AppErrorKind.weakPassword:
      return l.errWeakPassword;
    case AppErrorKind.permissionDenied:
      return l.errPermission;
    case AppErrorKind.unreachable:
      return l.errUnreachable;
    case AppErrorKind.timeout:
      return l.errTimeout;
    case AppErrorKind.notFound:
      return l.errNotFound;
    case AppErrorKind.needsIndex:
      return l.errNeedsIndex;
    case AppErrorKind.aborted:
      return l.errAborted;
    case AppErrorKind.authFailed:
      return l.errAuthFailed;
    case AppErrorKind.registrationFailed:
      return l.errRegistrationFailed;
    case AppErrorKind.slotMissing:
      return l.errSlotMissing;
    case AppErrorKind.slotUnavailable:
      return l.errSlotUnavailable;
    case AppErrorKind.appointmentMissing:
      return l.errAppointmentMissing;
    case AppErrorKind.slotBooked:
      return l.errSlotBooked;
    case AppErrorKind.endBeforeStart:
      return l.errEndBeforeStart;
    case AppErrorKind.slotInPast:
      return l.errSlotInPast;
    case AppErrorKind.slotOverlaps:
      return l.errSlotOverlaps;
    case AppErrorKind.cancelFirst:
      return l.errCancelFirst;
    case AppErrorKind.alreadyWaiting:
      return l.errAlreadyWaiting;
    case AppErrorKind.offerExpired:
      return l.errOfferExpired;
    case AppErrorKind.subscriptionEnded:
      return l.errSubscriptionEnded;
    case AppErrorKind.generic:
      return l.errGeneric;
  }
}

AppErrorKind _authKind(String code) {
  switch (code) {
    case 'invalid-email':
      return AppErrorKind.invalidEmailAddress;
    case 'user-disabled':
      return AppErrorKind.userDisabled;
    case 'user-not-found':
    case 'wrong-password':
    case 'invalid-credential':
      return AppErrorKind.wrongCredentials;
    case 'email-already-in-use':
      return AppErrorKind.emailInUse;
    case 'weak-password':
      return AppErrorKind.weakPassword;
    case 'network-request-failed':
      return AppErrorKind.network;
    case 'too-many-requests':
      return AppErrorKind.tooManyAttempts;
    default:
      return AppErrorKind.authFailed;
  }
}

AppErrorKind _firestoreKind(String code) {
  switch (code) {
    case 'permission-denied':
      return AppErrorKind.permissionDenied;
    case 'unavailable':
    case 'network-request-failed':
      return AppErrorKind.unreachable;
    case 'deadline-exceeded':
      return AppErrorKind.timeout;
    case 'not-found':
      return AppErrorKind.notFound;
    case 'failed-precondition':
      return AppErrorKind.needsIndex;
    case 'aborted':
      return AppErrorKind.aborted;
    default:
      return AppErrorKind.generic;
  }
}
