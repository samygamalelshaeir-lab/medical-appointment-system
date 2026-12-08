import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/doctor_model.dart';
import '../models/time_slot_model.dart';
import '../models/user_model.dart';
import '../services/firestore_service.dart';
import '../widgets/state_widgets.dart';
import 'booking_screen.dart';
import '../utils/error_messages.dart';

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
    final service = FirestoreService();
    final dateFormat = DateFormat('EEE, d MMM yyyy');
    final timeFormat = DateFormat('h:mm a');

    return Scaffold(
      appBar: AppBar(title: Text('Dr. ${doctor.name}')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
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
                              'Dr. ${doctor.name}',
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            Text(doctor.specialty),
                            Row(
                              children: [
                                const Icon(Icons.star, size: 16, color: Colors.amber),
                                const SizedBox(width: 4),
                                Text(
                                  doctor.rating > 0
                                      ? doctor.rating.toStringAsFixed(1)
                                      : 'New doctor',
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  if (doctor.bio.isNotEmpty) ...[
                    Text(
                      'About',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 6),
                    Text(doctor.bio),
                    const SizedBox(height: 16),
                  ],
                  _InfoRow(
                    icon: Icons.local_hospital_outlined,
                    label: 'Clinic',
                    value: doctor.clinicName.isEmpty ? 'Not added yet' : doctor.clinicName,
                  ),
                  _InfoRow(
                    icon: Icons.location_on_outlined,
                    label: 'Address',
                    value: doctor.clinicAddress.isEmpty
                        ? 'Not added yet'
                        : doctor.clinicAddress,
                  ),
                  _InfoRow(
                    icon: Icons.phone_outlined,
                    label: 'Phone',
                    value: doctor.phone,
                  ),
                  _InfoRow(
                    icon: Icons.payments_outlined,
                    label: 'Consultation fee',
                    value: '${doctor.consultationFee.toStringAsFixed(0)} EGP',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Available appointment slots',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          if (!user.isPatient)
            const EmptyView(
              message: 'Only patient accounts can book appointments.',
              icon: Icons.lock_outline,
            )
          else
            StreamBuilder<List<TimeSlotModel>>(
              stream: service.slotsForDoctor(doctor.uid, onlyAvailable: true),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const LoadingView();
                }
                if (snapshot.hasError) {
                  return ErrorView(message: 'Could not load slots: ${friendlyError(snapshot.error!)}');
                }

                final slots = snapshot.data ?? [];
                if (slots.isEmpty) {
                  return const EmptyView(
                    message: 'No available slots right now. Please check again later.',
                    icon: Icons.event_busy,
                  );
                }

                return Column(
                  children: slots.map((slot) {
                    return Card(
                      child: ListTile(
                        leading: const Icon(Icons.event_available),
                        title: Text(dateFormat.format(slot.startTime)),
                        subtitle: Text(
                          '${timeFormat.format(slot.startTime)} – ${timeFormat.format(slot.endTime)}',
                        ),
                        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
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
                    );
                  }).toList(),
                );
              },
            ),
        ],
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
