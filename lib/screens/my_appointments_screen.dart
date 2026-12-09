import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../models/appointment_model.dart';
import '../models/time_slot_model.dart';
import '../models/user_model.dart';
import '../services/firestore_service.dart';
import '../utils/constants.dart';
import '../utils/payment_labels.dart';
import '../utils/error_messages.dart';
import '../utils/specialty_labels.dart';
import '../widgets/appointment_actions.dart';
import '../widgets/language_toggle.dart';
import '../widgets/mode_chip.dart';
import '../widgets/state_widgets.dart';
import '../widgets/patient_updates.dart';
import '../widgets/status_chip.dart';
import '../widgets/turn_badge.dart';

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
      case 'pending':
        return appointments.where((a) => a.needsDoctorDecision).toList();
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
    final l = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.cancelAppointmentQ),
        content: Text(l.cancelAppointmentBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l.keepAppointment),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l.cancelAppointment),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await _service.cancelAppointment(appointment);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l.appointmentCancelled)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(friendlyError(e, l))),
      );
    }
  }

  Future<void> _confirmDelete(AppointmentModel appointment) async {
    final l = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.deleteRecordQ),
        content: Text(l.deleteRecordBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l.keepRecord),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l.deleteRecord),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await _service.deleteAppointment(appointment);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l.recordDeleted)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(friendlyError(e, l))),
      );
    }
  }

  Future<void> _updateStatus(
    AppointmentModel appointment,
    String status,
  ) async {
    final l = AppLocalizations.of(context);
    try {
      await _service.updateAppointmentStatus(appointment, status);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l.markedAs(status))),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(friendlyError(e, l))),
      );
    }
  }

  Future<void> _reschedule(AppointmentModel appointment) async {
    final outerContext = context;
    final l = AppLocalizations.of(context);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        final dateFormat = DateFormat.yMMMEd(l.localeName);
        final timeFormat = DateFormat.jm(l.localeName);

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l.chooseNewSlot,
                  style: Theme.of(sheetContext).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                StreamBuilder<List<TimeSlotModel>>(
                  stream: _service.availableSlotsForDoctor(
                    appointment.doctorId,
                  ),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Padding(
                        padding: EdgeInsets.all(24),
                        child: LoadingView(),
                      );
                    }
                    if (snapshot.hasError) {
                      return ErrorView(
                        message: l.couldNotLoadSlots(
                          friendlyError(snapshot.error!, l),
                        ),
                      );
                    }

                    final slots = snapshot.data ?? [];
                    if (slots.isEmpty) {
                      return EmptyView(
                        message: l.noAlternativeSlots,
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
                            leading: Icon(
                              slot.isOnline
                                  ? Icons.videocam_outlined
                                  : Icons.event_available,
                            ),
                            title: Text(dateFormat.format(slot.startTime)),
                            subtitle: Text(
                              '${timeFormat.format(slot.startTime)} – '
                              '${timeFormat.format(slot.endTime)}',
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
                                  SnackBar(content: Text(l.rescheduled)),
                                );
                              } catch (e) {
                                if (!mounted) return;
                                ScaffoldMessenger.of(outerContext).showSnackBar(
                                  SnackBar(
                                    content: Text(friendlyError(e, l)),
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
    final l = AppLocalizations.of(context);
    final dateFormat = DateFormat.yMMMEd(l.localeName);
    final timeFormat = DateFormat.jm(l.localeName);
    final isDoctor = widget.user.isDoctor;

    return Scaffold(
      appBar: AppBar(
        title: Text(isDoctor ? l.patientAppointments : l.myAppointments),
        actions: const [LanguageToggle()],
      ),
      body: Column(
        children: [
          if (!isDoctor) PatientUpdates(patientId: widget.user.uid),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsetsDirectional.fromSTEB(20, 16, 20, 8),
            child: Row(
              children: [
                if (isDoctor)
                  _FilterChip(
                    label: l.filterPending,
                    value: 'pending',
                    selected: _filter,
                    onSelected: (value) => setState(() => _filter = value),
                  ),
                _FilterChip(
                  label: l.filterUpcoming,
                  value: 'upcoming',
                  selected: _filter,
                  onSelected: (value) => setState(() => _filter = value),
                ),
                _FilterChip(
                  label: l.filterPast,
                  value: 'past',
                  selected: _filter,
                  onSelected: (value) => setState(() => _filter = value),
                ),
                _FilterChip(
                  label: l.filterCancelled,
                  value: 'cancelled',
                  selected: _filter,
                  onSelected: (value) => setState(() => _filter = value),
                ),
                _FilterChip(
                  label: l.filterAll,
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
                    message: l.couldNotLoadAppointments(
                      friendlyError(snapshot.error!, l),
                    ),
                  );
                }

                final appointments = _filtered(snapshot.data ?? []);
                if (appointments.isEmpty) {
                  return EmptyView(
                    message: l.noAppointmentsCategory,
                    icon: Icons.calendar_month_outlined,
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.all(20),
                  itemCount: appointments.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final appointment = appointments[index];
                    final title = isDoctor
                        ? appointment.patientName
                        : l.drName(appointment.doctorName);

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
                                AppointmentStatusChip(appointment: appointment),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(specialtyLabel(appointment.specialty, l)),
                            const SizedBox(height: 8),
                            Text(
                              '${dateFormat.format(appointment.dateTime)} · '
                              '${timeFormat.format(appointment.dateTime)} – '
                              '${timeFormat.format(appointment.endTime)}',
                            ),
                            const SizedBox(height: 8),
                            ModeChip(
                              isOnline: appointment.isOnline,
                              compact: true,
                            ),
                            if (!isDoctor &&
                                appointment.isUpcoming) ...[
                              const SizedBox(height: 10),
                              TurnBadge(
                                doctorId: appointment.doctorId,
                                dateTime: appointment.dateTime,
                                position: appointment.position,
                              ),
                            ],
                            if (appointment.isUrgent) ...[
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  const Icon(
                                    Icons.priority_high,
                                    size: 16,
                                    color: Colors.red,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    l.urgentBadge,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      appointment.urgentIsPending
                                          ? l.urgentPendingNote
                                          : appointment.urgentIsApproved
                                              ? l.urgentApproved
                                              : l.urgentDeclined,
                                      style: const TextStyle(fontSize: 13),
                                    ),
                                  ),
                                ],
                              ),
                              if (appointment.urgentDecidedBy.isNotEmpty)
                                Text(
                                  l.urgentDecisionLine(
                                    appointment.urgentDecidedBy,
                                    timeFormat.format(
                                      appointment.urgentDecidedAt ??
                                          appointment.dateTime,
                                    ),
                                  ),
                                  style: const TextStyle(fontSize: 13),
                                ),
                            ],
                            if (appointment.reason.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Text(l.reasonPrefix(appointment.reason)),
                            ],
                            if (appointment.hasPayment) ...[
                              const SizedBox(height: 6),
                              Text(
                                l.paymentLine(
                                  paymentMethodLabelOf(
                                    l,
                                    appointment.paymentMethod,
                                  ),
                                ),
                              ),
                            ],
                            if (appointment.isOnline &&
                                appointment.isAccepted &&
                                appointment.isUpcoming) ...[
                              const SizedBox(height: 6),
                              Text(
                                appointment.feeReceived
                                    ? l.feeReceived
                                    : l.feePendingDoctor,
                                style: TextStyle(
                                  color: appointment.feeReceived
                                      ? Colors.green.shade700
                                      : Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant,
                                ),
                              ),
                            ],
                            if (appointment.isUpcoming) ...[
                              const SizedBox(height: 14),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  if (isDoctor &&
                                      appointment.needsDoctorDecision)
                                    ApprovalActions(appointment: appointment),
                                  if (isDoctor &&
                                      appointment.isOnline &&
                                      appointment.isAccepted &&
                                      !appointment.feeReceived)
                                    FeeReceivedButton(
                                      appointment: appointment,
                                    ),
                                  if (appointment.isOnline &&
                                      appointment.isAccepted &&
                                      appointment.meetingUrl.isNotEmpty)
                                    JoinCallButton(url: appointment.meetingUrl),
                                  if (!isDoctor)
                                    OutlinedButton.icon(
                                      onPressed: () => _reschedule(appointment),
                                      icon: const Icon(Icons.schedule_outlined),
                                      label: Text(l.chooseNewSlot),
                                    ),
                                  if (isDoctor)
                                    OutlinedButton.icon(
                                      onPressed: () => _updateStatus(
                                        appointment,
                                        'completed',
                                      ),
                                      icon: const Icon(Icons.done_all_outlined),
                                      label: Text(l.statusCompleted),
                                    ),
                                  TextButton.icon(
                                    onPressed: () =>
                                        _confirmCancel(appointment),
                                    icon: const Icon(Icons.cancel_outlined),
                                    label: Text(l.cancelAppointment),
                                  ),
                                ],
                              ),
                            ],
                            if (appointment.isCancelled) ...[
                              const SizedBox(height: 10),
                              Align(
                                alignment: AlignmentDirectional.centerEnd,
                                child: TextButton.icon(
                                  onPressed: () => _confirmDelete(appointment),
                                  icon: const Icon(Icons.delete_outline),
                                  label: Text(l.deleteRecord),
                                ),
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
      padding: const EdgeInsetsDirectional.only(end: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected == value,
        onSelected: (_) => onSelected(value),
      ),
    );
  }
}
