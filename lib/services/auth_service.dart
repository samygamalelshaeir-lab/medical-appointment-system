import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/doctor_model.dart';
import '../models/user_model.dart';
import '../utils/constants.dart';
import '../utils/error_messages.dart';

class AuthService {
  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  AuthService({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  User? get currentUser => _auth.currentUser;

  Future<void> signIn({
    required String email,
    required String password,
  }) async {
    await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<UserModel> register({
    required String name,
    required String email,
    required String password,
    required String phone,
    required String role,
    String specialty = 'General Medicine',
    bool consentAccepted = false,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final firebaseUser = credential.user;
    if (firebaseUser == null) {
      throw const AppError(AppErrorKind.registrationFailed);
    }

    await firebaseUser.updateDisplayName(name.trim());

    final user = UserModel(
      uid: firebaseUser.uid,
      name: name.trim(),
      email: email.trim(),
      phone: phone.trim(),
      role: role,
      consentAccepted: consentAccepted,
      consentVersion: AppConstants.consentVersion,
    );

    try {
      await _firestore
          .collection(AppConstants.usersCollection)
          .doc(user.uid)
          .set(user.toMap());

      if (role == AppConstants.roleDoctor) {
        final doctor = DoctorModel(
          uid: user.uid,
          name: user.name,
          email: user.email,
          phone: user.phone,
          specialty: specialty,
        );
        await _firestore
            .collection(AppConstants.doctorsCollection)
            .doc(user.uid)
            .set(doctor.toMap());
      }
    } catch (_) {
      // Roll back the Auth account so a failed profile write does not leave
      // an account without a profile (the email stays free for a retry).
      try {
        await firebaseUser.delete();
      } catch (_) {}
      rethrow;
    }

    return user;
  }

  Future<void> sendPasswordReset(String email) async {
    await _auth.sendPasswordResetEmail(email: email.trim());
  }

  Future<void> signOut() => _auth.signOut();
}
