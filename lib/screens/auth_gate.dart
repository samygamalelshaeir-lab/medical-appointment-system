import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../utils/error_messages.dart';
import '../widgets/state_widgets.dart';
import 'consent_gate_screen.dart';
import 'login_screen.dart';
import 'main_shell.dart';

/// Protects the authenticated part of the app.
///
/// Unauthenticated users only see the login flow. Authenticated users are
/// routed to the role-based main shell after their Firestore profile loads.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final authService = AuthService();
    final firestoreService = FirestoreService();

    return StreamBuilder<User?>(
      stream: authService.authStateChanges,
      builder: (context, authSnapshot) {
        if (authSnapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: LoadingView());
        }

        final firebaseUser = authSnapshot.data;
        if (firebaseUser == null) {
          return const LoginScreen();
        }

        return StreamBuilder<UserModel?>(
          stream: firestoreService.userStream(firebaseUser.uid),
          builder: (context, userSnapshot) {
            if (userSnapshot.connectionState == ConnectionState.waiting) {
              return const Scaffold(body: LoadingView());
            }
            if (userSnapshot.hasError) {
              return Scaffold(
                body: ErrorView(
                  message: l.couldNotLoadProfile(
                    friendlyError(userSnapshot.error!, l),
                  ),
                ),
              );
            }

            final user = userSnapshot.data;
            if (user == null) {
              return Scaffold(
                body: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          l.profileMissing,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: authService.signOut,
                          child: Text(l.signOut),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }

            // An account with no consent record has to agree first.
            if (!user.consentAccepted) {
              return ConsentGateScreen(user: user);
            }

            return MainShell(user: user);
          },
        );
      },
    );
  }
}
