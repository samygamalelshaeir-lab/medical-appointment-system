import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/appointment_model.dart';
import '../models/time_slot_model.dart';
import '../models/user_model.dart';
import '../services/firestore_service.dart';
import '../widgets/state_widgets.dart';
import '../utils/error_messages.dart';

class MyAppointmentsScreen extends StatefulWidget {
  final UserModel user;

  const MyAppointmentsScreen({super.key, required this.user});

  @override
  State<MyAppointmentsScreen> createState() => _MyAppointmentsScreenState();
}

class _MyAppointmentsScreenState extends State<MyAppointmentsScreen> {
  final _service = FirestoreService();
  String _filter = 'upcoming';

  Stream<List<AppointmentModel>> get _stream {
    return widget.user.isDoctor
        ? _service.doctorAppointments(widget.user.uid)
        : _service.patientAppointments(widget.user.uid);
  }

  List<AppointmentModel> _filtered(List<AppointmentModel> appointments) {
    switch (_filter) {
      case 'past':
        return appointments
            .where((a) => !a.isCancelled && !a.isUpcoming)
            .toList();
      case 'cancelled':
        return appointments.where((a) => a.isCancelled).toList();
      case 'all':
        return appointments;
      default:
        return appointments.where((a) => a.isUpcoming).toList();
    }
  }

  Future<void> _confirmCancel(AppointmentModel appointment) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel appointment?'),
        content: const Text(
          'The appointment will be cancelled and the time slot will become available again.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep appointment'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Cancel appointment'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await _service.cancelAppointment(appointment);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Appointment cancelled.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(friendlyError(e))),
      );
    }
  }

  Future<void> _confirmDelete(AppointmentModel appointment) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this record?'),
        content: const Text(
          'The cancelled appointment will be permanently removed from your history.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep record'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await _service.deleteAppointment(appointment);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Appointment record deleted.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(friendlyError(e))),
      );
    }
  }

  Future<void> _updateStatus(AppointmentModel appointment, String status) async {
    try {
      await _service.updateAppointmentStatus(appointment, status);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Appointment marked as $status.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(friendlyError(e))),
      );
    }
  }

  Future<void> _reschedule(AppointmentModel appointment) async {
    final outerContext = context;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        final dateFormat = DateFormat('EEE, d MMM yyyy');
        final timeFormat = DateFormat('h:mm a');

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Choose a new slot',
                  style: Theme.of(sheetContext).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                StreamBuilder<List<TimeSlotModel>>(
                  stream: _service.slotsForDoctor(
                    appointment.doctorId,
                    onlyAvailable: true,
                  ),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Padding(
                        padding: EdgeInsets.all(24),
                        child: LoadingView(),
                      );
                    }
                    if (snapshot.hasError) {
                      return ErrorView(message: 'Could not load slots: ${friendlyError(snapshot.error!)}');
                    }

                    final slots = snapshot.data ?? [];
                    if (slots.isEmpty) {
                      return const EmptyView(
                        message: 'No alternative slots are available right now.',
                        icon: Icons.event_busy,
                      );
                    }

                    return Flexible(
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: slots.length,
                        itemBuilder: (context, index) {
                          final slot = slots[index];
                          return ListTile(
                            leading: const Icon(Icons.event_available),
                            title: Text(dateFormat.format(slot.startTime)),
                            subtitle: Text(
                              '${timeFormat.format(slot.startTime)} – ${timeFormat.format(slot.endTime)}',
                            ),
                            onTap: () async {
                              Navigator.pop(sheetContext);
                              try {
                                await _service.rescheduleAppointment(
                                  appointment: appointment,
                                  newSlot: slot,
                                );
                                if (!mounted) return;
                                ScaffoldMessenger.of(outerContext).showSnackBar(
                                  const SnackBar(
                                    content: Text('Appointment rescheduled.'),
                                  ),
                                );
                              } catch (e) {
                                if (!mounted) return;
                                ScaffoldMessenger.of(outerContext).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      friendlyError(e),
                                    ),
                                  ),
                                );
                              }
                            },
                          );
                        },
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('EEE, d MMM yyyy');
    final timeFormat = DateFormat('h:mm a');

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.user.isDoctor ? 'Patient appointments' : 'My appointments'),
      ),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Row(
              children: [
                _FilterChip(
                  label: 'Upcoming',
                  value: 'upcoming',
                  selected: _filter,
                  onSelected: (value) => setState(() => _filter = value),
                ),
                _FilterChip(
                  label: 'Past',
                  value: 'past',
                  selected: _filter,
                  onSelected: (value) => setState(() => _filter = value),
                ),
                _FilterChip(
                  label: 'Cancelled',
                  value: 'cancelled',
                  selected: _filter,
                  onSelected: (value) => setState(() => _filter = value),
                ),
                _FilterChip(
                  label: 'All',
                  value: 'all',
                  selected: _filter,
                  onSelected: (value) => setState(() => _filter = value),
                ),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<List<AppointmentModel>>(
              stream: _stream,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const LoadingView();
                }
                if (snapshot.hasError) {
                  return ErrorView(
                    message: 'Could not load appointments: ${friendlyError(snapshot.error!)}',
                  );
                }

                final appointments = _filtered(snapshot.data ?? []);
                if (appointments.isEmpty) {
                  return const EmptyView(
                    message: 'No appointments in this category yet.',
                    icon: Icons.calendar_month_outlined,
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.all(20),
                  itemCount: appointments.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final appointment = appointments[index];
                    final title = widget.user.isDoctor
                        ? appointment.patientName
                        : 'Dr. ${appointment.doctorName}';

                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    title,
                                    style: const TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                Chip(label: Text(appointment.status)),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(appointment.specialty),
                            const SizedBox(height: 8),
                            Text(
                              '${dateFormat.format(appointment.dateTime)} · '
                              '${timeFormat.format(appointment.dateTime)} – '
                              '${timeFormat.format(appointment.endTime)}',
                            ),
                            if (appointment.reason.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Text('Reason: ${appointment.reason}'),
                            ],
                            if (appointment.isCancelled) ...[
                              const SizedBox(height: 10),
                              Align(
                                alignment: Alignment.centerRight,
                                child: TextButton.icon(
                                  onPressed: () => _confirmDelete(appointment),
                                  icon: const Icon(Icons.delete_outline),
                                  label: const Text('Delete record'),
                                ),
                              ),
                            ],
                            if (appointment.isUpcoming) ...[
                              const SizedBox(height: 14),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  if (!widget.user.isDoctor)
                                    OutlinedButton.icon(
                                      onPressed: () => _reschedule(appointment),
                                      icon: const Icon(Icons.schedule_outlined),
                                      label: const Text('Reschedule'),
                                    ),
                                  if (widget.user.isDoctor &&
                                      appointment.status == 'upcoming')
                                    OutlinedButton.icon(
                                      onPressed: () =>
                                          _updateStatus(appointment, 'confirmed'),
                                      icon: const Icon(Icons.check_circle_outline),
                                      label: const Text('Confirm'),
                                    ),
                                  if (widget.user.isDoctor)
                                    OutlinedButton.icon(
                                      onPressed: () =>
                                          _updateStatus(appointment, 'completed'),
                                      icon: const Icon(Icons.done_all_outlined),
                                      label: const Text('Complete'),
                                    ),
                                  TextButton.icon(
                                    onPressed: () => _confirmCancel(appointment),
                                    icon: const Icon(Icons.cancel_outlined),
                                    label: const Text('Cancel'),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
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

class _FilterChip extends StatelessWidget {
  final String label;
  final String value;
  final String selected;
  final ValueChanged<String> onSelected;

  const _FilterChip({
    required this.label,
    required this.value,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected == value,
        onSelected: (_) => onSelected(value),
      ),
    );
  }
}
