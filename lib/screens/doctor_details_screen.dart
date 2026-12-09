import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../models/doctor_model.dart';
import '../models/time_slot_model.dart';
import '../models/user_model.dart';
import '../services/firestore_service.dart';
import '../utils/error_messages.dart';
import '../utils/specialty_labels.dart';
import '../widgets/language_toggle.dart';
import '../widgets/mode_chip.dart';
import '../widgets/state_widgets.dart';
import '../widgets/waiting_list.dart';
import 'booking_screen.dart';

class DoctorDetailsScreen extends StatelessWidget {
  final UserModel user;
  final DoctorModel doctor;

  const DoctorDetailsScreen({
    super.key,
    required this.user,
    required this.doctor,
  });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final service = FirestoreService();
    final dateFormat = DateFormat.yMMMEd(l.localeName);
    final timeFormat = DateFormat.jm(l.localeName);

    return Scaffold(
      appBar: AppBar(
        title: Text(l.drName(doctor.name)),
        actions: const [LanguageToggle()],
      ),
      body: StreamBuilder<List<TimeSlotModel>>(
        stream: service.availableSlotsForDoctor(doctor.uid),
        builder: (context, snapshot) {
          final slots = snapshot.data ?? [];
          final availableSlots =
              slots.where((slot) => slot.isAvailable).toList();
          final offersOnline = slots.any((slot) => slot.isOnline);

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              if (user.isPatient) ...[
                JoinWaitingListCard(user: user, doctor: doctor),
                const SizedBox(height: 16),
              ],
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const CircleAvatar(
                            radius: 32,
                            child: Icon(Icons.medical_services, size: 30),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l.drName(doctor.name),
                                  style: Theme.of(context).textTheme.titleLarge,
                                ),
                                Text(specialtyLabel(doctor.specialty, l)),
                                if (doctor.isVerified)
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.verified,
                                        size: 16,
                                        color: Colors.blue,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        l.verifiedBadge,
                                        style: const TextStyle(
                                          color: Colors.blue,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.star,
                                      size: 16,
                                      color: Colors.amber,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      doctor.rating > 0
                                          ? doctor.rating.toStringAsFixed(1)
                                          : l.newDoctor,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (offersOnline) ...[
                        const SizedBox(height: 16),
                        const ModeChip(isOnline: true),
                      ],
                      const SizedBox(height: 20),
                      if (doctor.bio.isNotEmpty) ...[
                        Text(
                          l.about,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 6),
                        Text(doctor.bio),
                        const SizedBox(height: 16),
                      ],
                      _InfoRow(
                        icon: Icons.local_hospital_outlined,
                        label: l.clinic,
                        value: doctor.clinicName.isEmpty
                            ? l.notAddedYet
                            : doctor.clinicName,
                      ),
                      _InfoRow(
                        icon: Icons.location_on_outlined,
                        label: l.address,
                        value: doctor.clinicAddress.isEmpty
                            ? l.notAddedYet
                            : doctor.clinicAddress,
                      ),
                      _InfoRow(
                        icon: Icons.phone_outlined,
                        label: l.phone,
                        value: doctor.phone,
                      ),
                      _InfoRow(
                        icon: Icons.payments_outlined,
                        label: l.consultationFee,
                        value: l.egp(doctor.consultationFee.toStringAsFixed(0)),
                      ),
                      _InfoRow(
                        icon: Icons.bolt_outlined,
                        label: l.urgentConsultationFee,
                        value: l.egp(doctor.effectiveUrgentFee.toStringAsFixed(0)),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                l.availableSlotsTitle,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              if (!user.isPatient)
                EmptyView(
                  message: l.onlyPatientsBook,
                  icon: Icons.lock_outline,
                )
              else if (snapshot.connectionState == ConnectionState.waiting)
                const SizedBox(height: 180, child: LoadingView())
              else if (snapshot.hasError)
                ErrorView(
                  message: l.couldNotLoadSlots(
                    friendlyError(snapshot.error!, l),
                  ),
                )
              else if (availableSlots.isEmpty)
                EmptyView(
                  message: l.noSlotsNow,
                  icon: Icons.event_busy,
                )
              else
                ...availableSlots.map((slot) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Card(
                      child: ListTile(
                        leading: Icon(
                          slot.isOnline
                              ? Icons.videocam_outlined
                              : Icons.event_available,
                        ),
                        title: Text(dateFormat.format(slot.startTime)),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 4),
                            Text(
                              '${timeFormat.format(slot.startTime)} – '
                              '${timeFormat.format(slot.endTime)}',
                            ),
                            const SizedBox(height: 6),
                            ModeChip(isOnline: slot.isOnline),
                          ],
                        ),
                        trailing: const Icon(Icons.arrow_forward),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => BookingScreen(
                                user: user,
                                doctor: doctor,
                                slot: slot,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  );
                }),
            ],
          );
        },
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
                Text(value),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
