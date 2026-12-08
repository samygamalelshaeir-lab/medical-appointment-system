import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../models/clinic_model.dart';
import '../models/doctor_model.dart';
import '../services/firestore_service.dart';
import '../utils/error_messages.dart';
import '../utils/specialty_labels.dart';
import '../widgets/clinic_brand.dart';
import '../widgets/state_widgets.dart';

/// Lets the owner of the app mark a doctor as verified and attach the doctor
/// to a clinic.
///
/// Only verified doctors are shown to patients, so this is how a real doctor
/// becomes visible after their identity has been checked. Attaching a doctor
/// to a clinic is what makes that doctor appear on the clinic's own link. The
/// security rules allow both changes to the owner account and to nobody else,
/// so the screen only appears for that account.
class AdminVerifyScreen extends StatefulWidget {
  const AdminVerifyScreen({super.key});

  @override
  State<AdminVerifyScreen> createState() => _AdminVerifyScreenState();
}

class _AdminVerifyScreenState extends State<AdminVerifyScreen> {
  final _service = FirestoreService();
  late final Stream<List<DoctorModel>> _doctors = _service.doctorsStream();
  late final Stream<List<ClinicModel>> _clinics = _service.clinicsStream();

  Future<void> _setClinic(DoctorModel doctor, ClinicModel? clinic) async {
    final l = AppLocalizations.of(context);
    try {
      await _service.setDoctorClinic(
        doctor.uid,
        clinicId: clinic?.id ?? '',
        clinicName: clinic?.name ?? '',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            clinic == null ? l.doctorDetached : l.doctorAttached(clinic.name),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(friendlyError(e, l))),
      );
    }
  }

  Future<void> _setVerified(DoctorModel doctor, bool value) async {
    final l = AppLocalizations.of(context);
    try {
      await _service.setDoctorVerified(doctor.uid, value);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(value ? l.doctorVerified : l.doctorUnverified),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(friendlyError(e, l))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final arabic = showingArabic(context);

    return Scaffold(
      appBar: AppBar(title: Text(l.verifyDoctorsTitle)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Text(l.verifyDoctorsSubtitle),
          ),
          Expanded(
            child: StreamBuilder<List<ClinicModel>>(
              stream: _clinics,
              builder: (context, clinicSnapshot) {
                final clinics = clinicSnapshot.data ?? const <ClinicModel>[];
                return StreamBuilder<List<DoctorModel>>(
                  stream: _doctors,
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
                        final matches = clinics
                            .where((clinic) => clinic.id == doctor.clinicId)
                            .toList();
                        final attached =
                            matches.isEmpty ? null : matches.first;

                        return Card(
                          child: Column(
                            children: [
                              SwitchListTile(
                                value: doctor.isVerified,
                                title: Text(l.drName(doctor.name)),
                                subtitle:
                                    Text(specialtyLabel(doctor.specialty, l)),
                                secondary: Icon(
                                  doctor.isVerified
                                      ? Icons.verified
                                      : Icons.help_outline,
                                  color: doctor.isVerified ? Colors.blue : null,
                                ),
                                onChanged: (value) =>
                                    _setVerified(doctor, value),
                              ),
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  0,
                                  16,
                                  16,
                                ),
                                child: DropdownButtonFormField<String>(
                                  initialValue: attached?.id ?? '',
                                  decoration: InputDecoration(
                                    labelText: l.clinicLabel,
                                    prefixIcon: const Icon(
                                      Icons.local_hospital_outlined,
                                    ),
                                    isDense: true,
                                  ),
                                  items: [
                                    DropdownMenuItem(
                                      value: '',
                                      child: Text(l.noClinicAssigned),
                                    ),
                                    ...clinics.map(
                                      (clinic) => DropdownMenuItem(
                                        value: clinic.id,
                                        child: Text(
                                          clinic.displayName(arabic),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ),
                                  ],
                                  onChanged: (value) {
                                    final selected = clinics
                                        .where((clinic) => clinic.id == value)
                                        .toList();
                                    _setClinic(
                                      doctor,
                                      selected.isEmpty ? null : selected.first,
                                    );
                                  },
                                ),
                              ),
                            ],
                          ),
                        );
                      },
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
