import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../models/doctor_model.dart';
import '../services/firestore_service.dart';
import '../utils/error_messages.dart';
import '../utils/specialty_labels.dart';
import '../widgets/state_widgets.dart';

/// Lets the owner of the app mark a doctor as verified.
///
/// Only verified doctors are shown to patients, so this is how a real doctor
/// becomes visible after their identity has been checked. The security rules
/// allow the verified flag to be changed by the owner account and by nobody
/// else, so the screen only appears for that account.
class AdminVerifyScreen extends StatelessWidget {
  const AdminVerifyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final service = FirestoreService();

    return Scaffold(
      appBar: AppBar(title: Text(l.verifyDoctorsTitle)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Text(l.verifyDoctorsSubtitle),
          ),
          Expanded(
            child: StreamBuilder<List<DoctorModel>>(
              stream: service.doctorsStream(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const LoadingView();
                }
                if (snapshot.hasError) {
                  return ErrorView(
                    message: l.couldNotLoadDoctors(
                      friendlyError(snapshot.error!, l),
                    ),
                  );
                }

                final doctors = snapshot.data ?? [];
                if (doctors.isEmpty) {
                  return EmptyView(
                    message: l.noDoctorsYet,
                    icon: Icons.medical_services_outlined,
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.all(20),
                  itemCount: doctors.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final doctor = doctors[index];
                    return Card(
                      child: SwitchListTile(
                        value: doctor.isVerified,
                        title: Text(l.drName(doctor.name)),
                        subtitle: Text(specialtyLabel(doctor.specialty, l)),
                        secondary: Icon(
                          doctor.isVerified
                              ? Icons.verified
                              : Icons.help_outline,
                          color: doctor.isVerified ? Colors.blue : null,
                        ),
                        onChanged: (value) async {
                          try {
                            await service.setDoctorVerified(
                              doctor.uid,
                              value,
                            );
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  value ? l.doctorVerified : l.doctorUnverified,
                                ),
                              ),
                            );
                          } catch (e) {
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(friendlyError(e, l)),
                              ),
                            );
                          }
                        },
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
