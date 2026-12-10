import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../models/appointment_model.dart';
import '../models/doctor_model.dart';
import '../models/time_slot_model.dart';
import '../models/user_model.dart';
import '../services/firestore_service.dart';
import '../utils/error_messages.dart';
import '../utils/turn_queue.dart';
import '../widgets/appointment_actions.dart';
import '../widgets/language_toggle.dart';
import '../widgets/mode_chip.dart';
import '../utils/constants.dart';
import '../widgets/state_widgets.dart';
import '../widgets/waiting_list.dart';
import '../widgets/status_chip.dart';
import '../widgets/whatsapp_confirm_button.dart';

class DoctorDashboardScreen extends StatelessWidget {
  final UserModel user;

  const DoctorDashboardScreen({super.key, required this.user});

  Future<void> _confirmDeleteSlot(
    BuildContext context,
    TimeSlotModel slot,
  ) async {
    final l = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.deleteSlotQ),
        content: Text(l.deleteSlotBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l.keepSlot),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l.deleteSlot),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    try {
      await FirestoreService().deleteSlot(slot.id);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l.slotDeleted)),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(friendlyError(e, l))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final service = FirestoreService();
    final dateFormat = DateFormat.yMMMEd(l.localeName);
    final timeFormat = DateFormat.jm(l.localeName);

    return Scaffold(
      appBar: AppBar(
        title: Text(l.doctorDashboard),
        actions: const [LanguageToggle()],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          builder: (_) => _AddSlotSheet(doctorId: user.uid),
        ),
        icon: const Icon(Icons.add),
        label: Text(l.addSlot),
      ),
      body: StreamBuilder<DoctorModel?>(
        stream: service.doctorStream(user.uid),
        builder: (context, doctorSnapshot) {
          final doctor = doctorSnapshot.data;
          final delayMinutes = doctor == null
              ? 0
              : delayForDay(
                  delayDate: doctor.delayDate,
                  delayMinutes: doctor.delayMinutes,
                  day: DateTime.now(),
                );
          return StreamBuilder<List<TimeSlotModel>>(
        stream: service.slotsForDoctor(user.uid),
        builder: (context, slotSnapshot) {
          return StreamBuilder<List<AppointmentModel>>(
            stream: service.doctorAppointments(user.uid),
            builder: (context, appointmentSnapshot) {
              final slots = slotSnapshot.data ?? [];
              final appointments = appointmentSnapshot.data ?? [];
              final availableCount = slots.where((s) => s.isAvailable).length;
              final pendingCount =
                  appointments.where((a) => a.needsDoctorDecision).length;
              final upcomingCount = appointments
                  .where((a) => a.isUpcoming && a.isAccepted)
                  .length;
              final upcomingAppointments =
                  appointments.where((a) => a.isUpcoming).toList();

              return ListView(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 96),
                children: [
                  Text(
                    l.helloDoctor(user.name),
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 6),
                  Text(l.dashboardSubtitle),
                  const SizedBox(height: 20),
                  if (doctor != null) ...[
                    _DelayCard(doctor: doctor),
                    const SizedBox(height: 12),
                    _QueueCard(doctor: doctor),
                    const SizedBox(height: 16),
                  ],
                  DoctorWaitingListSection(doctorId: user.uid),
                  const SizedBox(height: 20),
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: _StatCard(
                            icon: Icons.event_available,
                            label: l.availableSlotsStat,
                            value: '$availableCount',
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _StatCard(
                            icon: Icons.pending_actions_outlined,
                            label: l.pendingRequestsStat,
                            value: '$pendingCount',
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _StatCard(
                            icon: Icons.people_outline,
                            label: l.upcomingPatientsStat,
                            value: '$upcomingCount',
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),
                  Text(
                    l.yourTimeSlots,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  if (slotSnapshot.connectionState == ConnectionState.waiting)
                    const SizedBox(height: 160, child: LoadingView())
                  else if (slotSnapshot.hasError)
                    ErrorView(
                      message: l.couldNotLoadSlots(
                        friendlyError(slotSnapshot.error!, l),
                      ),
                    )
                  else if (slots.isEmpty)
                    EmptyView(
                      message: l.noSlotsYet,
                      icon: Icons.event_busy,
                    )
                  else
                    ...slots.map((slot) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Card(
                          child: ListTile(
                            leading: Icon(
                              slot.isAvailable
                                  ? Icons.event_available
                                  : Icons.event_busy,
                              color: slot.isAvailable
                                  ? Colors.green
                                  : Colors.orange,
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
                                ModeChip(
                                  isOnline: slot.isOnline,
                                  compact: true,
                                ),
                              ],
                            ),
                            trailing: slot.isAvailable
                                ? IconButton(
                                    icon: const Icon(Icons.delete_outline),
                                    onPressed: () =>
                                        _confirmDeleteSlot(context, slot),
                                  )
                                : const Icon(Icons.lock_outline),
                          ),
                        ),
                      );
                    }),
                  const SizedBox(height: 28),
                  Text(
                    l.bookedPatients,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  if (appointmentSnapshot.connectionState ==
                      ConnectionState.waiting)
                    const SizedBox(height: 160, child: LoadingView())
                  else if (appointmentSnapshot.hasError)
                    ErrorView(
                      message: l.couldNotLoadAppointments(
                        friendlyError(appointmentSnapshot.error!, l),
                      ),
                    )
                  else if (upcomingAppointments.isEmpty)
                    EmptyView(
                      message: l.noUpcomingPatients,
                      icon: Icons.people_outline,
                    )
                  else
                    ...upcomingAppointments.map((appointment) {
                      final place = turnPlaceFor(
                        daySlots: slots
                            .where((slot) =>
                                dayKey(slot.startTime) ==
                                dayKey(appointment.dateTime))
                            .toList(),
                        slotId: appointment.slotId,
                        delayMinutes: delayMinutes,
                      );
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        appointment.patientName,
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    AppointmentStatusChip(
                                      appointment: appointment,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  '${dateFormat.format(appointment.dateTime)} · '
                                  '${timeFormat.format(appointment.dateTime)}',
                                ),
                                const SizedBox(height: 8),
                                ModeChip(
                                  isOnline: appointment.isOnline,
                                  compact: true,
                                ),
                                if (place != null) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    '${timeFormat.format(place.turnTime)} · '
                                    '${l.turnPositionShort(place.position)}',
                                    style: TextStyle(
                                      color:
                                          Theme.of(context).colorScheme.primary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                                if (doctor != null &&
                                    appointment.urgentIsPending) ...[
                                  const SizedBox(height: 8),
                                  Chip(
                                    avatar: const Icon(
                                      Icons.priority_high,
                                      size: 16,
                                      color: Colors.red,
                                    ),
                                    label: Text(l.urgentBadge),
                                  ),
                                  if (appointment.urgentReason.isNotEmpty)
                                    Text(appointment.urgentReason),
                                  const SizedBox(height: 8),
                                  _UrgentActions(
                                    appointment: appointment,
                                    doctor: doctor,
                                  ),
                                ] else if (appointment.isUrgent) ...[
                                  const SizedBox(height: 8),
                                  Text(
                                    appointment.urgentIsApproved
                                        ? l.urgentApproved
                                        : l.urgentDeclined,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      color: appointment.urgentIsApproved
                                          ? Colors.red.shade700
                                          : null,
                                    ),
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
                                    ),
                                ],
                                if (appointment.source ==
                                    AppConstants
                                        .appointmentSourceWaitingList) ...[
                                  const SizedBox(height: 8),
                                  Chip(
                                    avatar: const Icon(
                                      Icons.hourglass_bottom,
                                      size: 16,
                                    ),
                                    label: Text(l.fromWaitingList),
                                  ),
                                ],
                                if (appointment.reason.isNotEmpty) ...[
                                  const SizedBox(height: 8),
                                  Text(
                                    l.reasonPrefix(appointment.reason),
                                  ),
                                ],
                                if (appointment.fee > 0) ...[
                                  const SizedBox(height: 8),
                                  Text(
                                    l.feeAmount(
                                      l.egp(appointment.fee.toStringAsFixed(0)),
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 12),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    if (appointment.status == 'upcoming')
                                      OutlinedButton(
                                        onPressed: () =>
                                            _markNoShow(context, appointment),
                                        child: Text(l.markNoShow),
                                      ),
                                    if (appointment.needsDoctorDecision)
                                      ApprovalActions(
                                        appointment: appointment,
                                      ),
                                    if (appointment.isOnline &&
                                        appointment.isAccepted &&
                                        !appointment.feeReceived)
                                      FeeReceivedButton(
                                        appointment: appointment,
                                      ),
                                    if (appointment.isOnline &&
                                        appointment.isAccepted &&
                                        appointment.meetingUrl.isNotEmpty)
                                      JoinCallButton(
                                        url: appointment.meetingUrl,
                                      ),
                                    if (!appointment.isCancelled)
                                      WhatsAppConfirmButton(
                                        phone: appointment.patientPhone,
                                        doctorName: appointment.doctorName,
                                        when: appointment.dateTime,
                                        position: place?.position ??
                                            appointment.position,
                                        fee: appointment.fee,
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                ],
              );
            },
          );
            },
          );
        },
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
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
        child: Column(
          children: [
            Icon(icon, size: 26),
            const SizedBox(height: 8),
            Text(
              value,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            Text(
              label,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

/// Form for publishing a new slot. The doctor picks the day, the time, and
/// whether the slot is a clinic visit or an online consultation.
class _AddSlotSheet extends StatefulWidget {
  final String doctorId;

  const _AddSlotSheet({required this.doctorId});

  @override
  State<_AddSlotSheet> createState() => _AddSlotSheetState();
}

class _AddSlotSheetState extends State<_AddSlotSheet> {
  final _service = FirestoreService();
  late DateTime _date;
  TimeOfDay _start = const TimeOfDay(hour: 10, minute: 0);
  TimeOfDay _end = const TimeOfDay(hour: 11, minute: 0);
  bool _isOnline = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    _date = DateTime(tomorrow.year, tomorrow.month, tomorrow.day);
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _pickTime({required bool isStart}) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: isStart ? _start : _end,
    );
    if (picked != null) {
      setState(() {
        if (isStart) {
          _start = picked;
        } else {
          _end = picked;
        }
      });
    }
  }

  Future<void> _save() async {
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final startTime = DateTime(
      _date.year,
      _date.month,
      _date.day,
      _start.hour,
      _start.minute,
    );
    final endTime = DateTime(
      _date.year,
      _date.month,
      _date.day,
      _end.hour,
      _end.minute,
    );

    setState(() => _isSaving = true);
    try {
      await _service.addSlot(
        doctorId: widget.doctorId,
        startTime: startTime,
        endTime: endTime,
        isOnline: _isOnline,
      );
      if (!mounted) return;
      Navigator.pop(context);
      messenger.showSnackBar(SnackBar(content: Text(l.slotAdded)));
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      messenger.showSnackBar(
        SnackBar(content: Text(friendlyError(e, l))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final dateFormat = DateFormat.yMMMEd(l.localeName);

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l.addSlot, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            Card(
              child: ListTile(
                leading: const Icon(Icons.calendar_month_outlined),
                title: Text(dateFormat.format(_date)),
                trailing: const Icon(Icons.edit_outlined),
                onTap: _pickDate,
              ),
            ),
            const SizedBox(height: 8),
            Card(
              child: ListTile(
                leading: const Icon(Icons.play_circle_outline),
                title: Text(l.startTimeLabel),
                subtitle: Text(_start.format(context)),
                trailing: const Icon(Icons.edit_outlined),
                onTap: () => _pickTime(isStart: true),
              ),
            ),
            const SizedBox(height: 8),
            Card(
              child: ListTile(
                leading: const Icon(Icons.stop_circle_outlined),
                title: Text(l.endTimeLabel),
                subtitle: Text(_end.format(context)),
                trailing: const Icon(Icons.edit_outlined),
                onTap: () => _pickTime(isStart: false),
              ),
            ),
            const SizedBox(height: 16),
            Text(l.slotTypeLabel),
            const SizedBox(height: 8),
            SegmentedButton<bool>(
              segments: [
                ButtonSegment(
                  value: false,
                  label: Text(l.inClinicVisit),
                  icon: const Icon(Icons.local_hospital_outlined),
                ),
                ButtonSegment(
                  value: true,
                  label: Text(l.onlineConsultation),
                  icon: const Icon(Icons.videocam_outlined),
                ),
              ],
              selected: {_isOnline},
              onSelectionChanged: (selection) {
                setState(() => _isOnline = selection.first);
              },
            ),
            if (_isOnline) ...[
              const SizedBox(height: 8),
              Text(l.onlineSlotHint),
            ],
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _isSaving ? null : _save,
              child: _isSaving
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(l.addSlot),
            ),
          ],
        ),
      ),
    );
  }
}

/// Records that the patient never turned up, frees the slot and lets the
/// waiting list have it.
Future<void> _markNoShow(
  BuildContext context,
  AppointmentModel appointment,
) async {
  final l = AppLocalizations.of(context);
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l.noShowQ),
      content: Text(l.noShowBody),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(l.cancel),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(l.markNoShow),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return;

  try {
    await FirestoreService().markNoShow(appointment);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l.noShowDone)),
    );
  } catch (e) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(friendlyError(e, l))),
    );
  }
}

/// "I am 30 minutes late" in one tap. The delay is kept on the doctor's own
/// profile for the day, so every patient still to be seen gets a new turn time
/// and the dashboard shows it straight away.
/// The clinic's control over today's line: start the day, call the next
/// patient as each visit ends, and say how long a visit usually takes.
///
/// Patients read these three numbers straight off the doctor's profile, so the
/// place and the wait they see are the clinic's own count, not a guess.
class _QueueCard extends StatefulWidget {
  final DoctorModel doctor;

  const _QueueCard({required this.doctor});

  @override
  State<_QueueCard> createState() => _QueueCardState();
}

class _QueueCardState extends State<_QueueCard> {
  final _service = FirestoreService();
  bool _busy = false;

  Future<void> _run(Future<void> Function() action) async {
    final l = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      await action();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(friendlyError(e, l))),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final started = widget.doctor.queueDay == dayKey(DateTime.now()) &&
        widget.doctor.queueServing > 0;
    final minutes = widget.doctor.averageVisitMinutes;

    return Card(
      color: started ? scheme.primaryContainer : null,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.linear_scale, color: started ? scheme.onPrimaryContainer : null),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    l.queueTitle,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              started
                  ? l.queueServing(widget.doctor.queueServing)
                  : l.queueNotStarted,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: started ? scheme.onPrimaryContainer : null,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                FilledButton.tonal(
                  onPressed: _busy
                      ? null
                      : () => _run(
                            () => started
                                ? _service.callNextPatient(widget.doctor)
                                : _service.startQueue(widget.doctor),
                          ),
                  child: _busy
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(started ? l.queueCallNext : l.queueStartDay),
                ),
                const Spacer(),
                IconButton(
                  onPressed: _busy || minutes <= 5
                      ? null
                      : () => _run(
                            () => _service.setAverageVisitMinutes(
                              widget.doctor,
                              minutes - 5,
                            ),
                          ),
                  icon: const Icon(Icons.remove_circle_outline),
                ),
                Text('$minutes'),
                IconButton(
                  onPressed: _busy || minutes >= 60
                      ? null
                      : () => _run(
                            () => _service.setAverageVisitMinutes(
                              widget.doctor,
                              minutes + 5,
                            ),
                          ),
                  icon: const Icon(Icons.add_circle_outline),
                ),
              ],
            ),
            Text(
              l.queueAverageLabel(minutes),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}


class _DelayCard extends StatefulWidget {
  final DoctorModel doctor;

  const _DelayCard({required this.doctor});

  @override
  State<_DelayCard> createState() => _DelayCardState();
}

class _DelayCardState extends State<_DelayCard> {
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    // Opening the dashboard numbers the day's queue, so every patient can see
    // their place without the doctor doing anything.
    FirestoreService()
        .syncQueuePositions(doctorId: widget.doctor.uid, day: DateTime.now())
        .catchError((_) => 0);
  }

  Future<void> _recordDelay() async {
    final l = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      final told = await FirestoreService()
          .recordDelay(doctor: widget.doctor, minutes: 30);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            told == 0 ? l.delayNobodyToTell : l.delayRecorded(told),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(friendlyError(e, l))),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final delay = delayForDay(
      delayDate: widget.doctor.delayDate,
      delayMinutes: widget.doctor.delayMinutes,
      day: DateTime.now(),
    );
    final scheme = Theme.of(context).colorScheme;

    return Card(
      color: delay == 0 ? null : scheme.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Icon(
              delay == 0 ? Icons.check_circle_outline : Icons.watch_later_outlined,
              color: delay == 0 ? Colors.green : scheme.onSecondaryContainer,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                delay == 0 ? l.delayOnTimeToday : l.delayRunningLate(delay),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            FilledButton.tonal(
              onPressed: _busy ? null : _recordDelay,
              child: _busy
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(l.imLate30),
            ),
          ],
        ),
      ),
    );
  }
}


/// Approve or decline an urgent request in one tap. The decision, who made it
/// and when are written onto the appointment, so both sides see the same
/// audit line.
class _UrgentActions extends StatefulWidget {
  final AppointmentModel appointment;
  final DoctorModel doctor;

  const _UrgentActions({required this.appointment, required this.doctor});

  @override
  State<_UrgentActions> createState() => _UrgentActionsState();
}

class _UrgentActionsState extends State<_UrgentActions> {
  bool _busy = false;

  Future<void> _decide({required bool approve}) async {
    final l = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      final service = FirestoreService();
      String message;
      if (approve) {
        final moved = await service.approveUrgent(
          appointment: widget.appointment,
          doctor: widget.doctor,
        );
        message = moved ? l.urgentApprovedSnack : l.urgentNoFreeSlot;
      } else {
        await service.declineUrgent(
          appointment: widget.appointment,
          doctor: widget.doctor,
        );
        message = l.urgentDeclinedSnack;
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(friendlyError(e, l))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        FilledButton(
          onPressed: _busy ? null : () => _decide(approve: true),
          child: Text(l.approveUrgent),
        ),
        OutlinedButton(
          onPressed: _busy ? null : () => _decide(approve: false),
          child: Text(l.declineUrgent),
        ),
      ],
    );
  }
}
