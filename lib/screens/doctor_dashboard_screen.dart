import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/appointment_model.dart';
import '../models/time_slot_model.dart';
import '../models/user_model.dart';
import '../services/firestore_service.dart';
import '../widgets/state_widgets.dart';
import '../utils/error_messages.dart';

class DoctorDashboardScreen extends StatelessWidget {
  final UserModel user;

  const DoctorDashboardScreen({super.key, required this.user});

  Future<void> _addSlot(BuildContext context) async {
    final service = FirestoreService();
    final now = DateTime.now();

    final date = await showDatePicker(
      context: context,
      initialDate: now.add(const Duration(days: 1)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
    );
    if (date == null || !context.mounted) return;

    final start = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 10, minute: 0),
    );
    if (start == null || !context.mounted) return;

    final end = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: start.hour + 1, minute: start.minute),
    );
    if (end == null || !context.mounted) return;

    final startTime = DateTime(date.year, date.month, date.day, start.hour, start.minute);
    final endTime = DateTime(date.year, date.month, date.day, end.hour, end.minute);

    try {
      await service.addSlot(
        doctorId: user.uid,
        startTime: startTime,
        endTime: endTime,
      );
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Time slot added.')),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(friendlyError(e))),
      );
    }
  }

  Future<void> _confirmDeleteSlot(BuildContext context, TimeSlotModel slot) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this slot?'),
        content: const Text('Patients will no longer be able to book this time.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep slot'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete slot'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    try {
      await FirestoreService().deleteSlot(slot.id);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Time slot deleted.')),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(friendlyError(e))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final service = FirestoreService();
    final dateFormat = DateFormat('EEE, d MMM yyyy');
    final timeFormat = DateFormat('h:mm a');

    return Scaffold(
      appBar: AppBar(title: const Text('Doctor dashboard')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _addSlot(context),
        icon: const Icon(Icons.add),
        label: const Text('Add slot'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 96),
        children: [
          Text(
            'Hello, Dr. ${user.name}',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 6),
          const Text('Manage your availability and booked patients.'),
          const SizedBox(height: 20),
          StreamBuilder<List<TimeSlotModel>>(
            stream: service.slotsForDoctor(user.uid),
            builder: (context, slotSnapshot) {
              return StreamBuilder<List<AppointmentModel>>(
                stream: service.doctorAppointments(user.uid),
                builder: (context, appointmentSnapshot) {
                  final slots = slotSnapshot.data ?? [];
                  final appointments = appointmentSnapshot.data ?? [];
                  final availableCount = slots.where((s) => s.isAvailable).length;
                  final upcomingCount = appointments.where((a) => a.isUpcoming).length;

                  return Row(
                    children: [
                      Expanded(
                        child: _StatCard(
                          icon: Icons.event_available,
                          label: 'Available slots',
                          value: '$availableCount',
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _StatCard(
                          icon: Icons.people_outline,
                          label: 'Upcoming patients',
                          value: '$upcomingCount',
                        ),
                      ),
                    ],
                  );
                },
              );
            },
          ),
          const SizedBox(height: 28),
          Text(
            'Your time slots',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          StreamBuilder<List<TimeSlotModel>>(
            stream: service.slotsForDoctor(user.uid),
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
                  message: 'No slots yet. Tap “Add slot” to publish your availability.',
                  icon: Icons.event_busy,
                );
              }

              return Column(
                children: slots.map((slot) {
                  return Card(
                    child: ListTile(
                      leading: Icon(
                        slot.isAvailable ? Icons.event_available : Icons.event_busy,
                        color: slot.isAvailable ? Colors.green : Colors.orange,
                      ),
                      title: Text(dateFormat.format(slot.startTime)),
                      subtitle: Text(
                        '${timeFormat.format(slot.startTime)} – ${timeFormat.format(slot.endTime)}\n${slot.status}',
                      ),
                      isThreeLine: true,
                      trailing: slot.isAvailable
                          ? IconButton(
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () => _confirmDeleteSlot(context, slot),
                            )
                          : const Icon(Icons.lock_outline),
                    ),
                  );
                }).toList(),
              );
            },
          ),
          const SizedBox(height: 28),
          Text(
            'Booked patients',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          StreamBuilder<List<AppointmentModel>>(
            stream: service.doctorAppointments(user.uid),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const LoadingView();
              }
              if (snapshot.hasError) {
                return ErrorView(
                  message: 'Could not load appointments: ${friendlyError(snapshot.error!)}',
                );
              }

              final appointments =
                  (snapshot.data ?? []).where((a) => a.isUpcoming).toList();
              if (appointments.isEmpty) {
                return const EmptyView(
                  message: 'No upcoming booked patients yet.',
                  icon: Icons.people_outline,
                );
              }

              return Column(
                children: appointments.map((appointment) {
                  return Card(
                    child: ListTile(
                      leading: const Icon(Icons.person_outline),
                      title: Text(appointment.patientName),
                      subtitle: Text(
                        '${dateFormat.format(appointment.dateTime)} · '
                        '${timeFormat.format(appointment.dateTime)}\n'
                        '${appointment.reason}',
                      ),
                      isThreeLine: true,
                      trailing: Chip(label: Text(appointment.status)),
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

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          children: [
            Icon(icon, size: 30),
            const SizedBox(height: 10),
            Text(
              value,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            Text(label, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
