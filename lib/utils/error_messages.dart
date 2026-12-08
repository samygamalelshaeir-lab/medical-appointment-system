import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Converts any thrown object into a short message that is safe to show to
/// the user (no stack traces, no raw "[cloud_firestore/...]" prefixes).
String friendlyError(Object error) {
  if (error is FirebaseAuthException) {
    switch (error.code) {
      case 'network-request-failed':
        return 'Network error. Check your connection and try again.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a moment and try again.';
      default:
        return error.message ?? 'Authentication failed. Please try again.';
    }
  }
  if (error is FirebaseException) {
    switch (error.code) {
      case 'permission-denied':
        return 'You do not have permission to perform this action.';
      case 'unavailable':
      case 'network-request-failed':
        return 'Cannot reach the server. Check your internet connection and try again.';
      case 'deadline-exceeded':
        return 'The request took too long. Please try again.';
      case 'not-found':
        return 'The requested record could not be found.';
      case 'failed-precondition':
        return 'The database needs an index for this query. Deploy firestore.indexes.json and try again.';
      case 'aborted':
        return 'The data changed while you were saving. Please try again.';
      default:
        return error.message ?? 'Something went wrong. Please try again.';
    }
  }
  final text = error.toString();
  return text.startsWith('Exception: ') ? text.substring(11) : text;
}
