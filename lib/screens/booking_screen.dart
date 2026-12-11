import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../models/doctor_model.dart';
import '../models/time_slot_model.dart';
import '../models/user_model.dart';
import '../services/firestore_service.dart';
import '../utils/booking_mode.dart';
import '../utils/specialty_labels.dart';
import '../utils/turn_queue.dart';
import '../utils/validators.dart';
import '../widgets/custom_text_field.dart';
import '../widgets/mode_chip.dart';
import 'payment_screen.dart';

class BookingScreen extends StatefulWidget {
  final UserModel user;
  final DoctorModel doctor;
  final TimeSlotModel slot;

  const BookingScreen({
    super.key,
    required this.user,
    required this.doctor,
    required this.slot,
  });

  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _reasonController = TextEditingController();
  final _urgentController = TextEditingController();

  bool _urgent = false;
  int _urgentLeft = 0;

  /// Whether the clinic is inside its paid month. Null while that is being
  /// read; a clinic with no end date recorded, or one whose read failed, is
  /// left open here because the booking itself re-checks before it writes.
  bool? _clinicOpen;

  /// How the patient will attend. It starts on the slot's own type and, on a
  /// clinic slot, the patient may switch it to an online consultation.
  late VisitMode _mode;

  @override
  void initState() {
    super.initState();
    _mode = BookingMode.defaultForSlot(slotIsOnline: widget.slot.isOnline);
    _loadUrgentPlaces();
    _loadClinicStatus();
  }

  /// The clinic stops taking bookings the day its paid month ends. Reading it
  /// here means the patient sees why before filling the form in.
  Future<void> _loadClinicStatus() async {
    if (widget.doctor.clinicId.isEmpty) {
      if (mounted) setState(() => _clinicOpen = true);
      return;
    }
    try {
      final clinic =
          await FirestoreService().clinicOnce(widget.doctor.clinicId);
      if (!mounted) return;
      setState(() => _clinicOpen = clinic?.isOpenAt(DateTime.now()) ?? true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _clinicOpen = true);
    }
  }

  /// How many urgent places the clinic still has for the day of this slot.
  Future<void> _loadUrgentPlaces() async {
    try {
      final service = FirestoreService();
      final doctor = await service.doctorOnce(widget.doctor.uid);
      var cap = 2;
      if (widget.doctor.clinicId.isNotEmpty) {
        final clinic =
            await service.clinicStream(widget.doctor.clinicId).first;
        cap = clinic?.urgentSlotsPerDay ?? cap;
      }
      final day = dayKey(widget.slot.startTime);
      final used =
          doctor != null && doctor.urgentDate == day ? doctor.urgentUsed : 0;
      if (!mounted) return;
      setState(() => _urgentLeft = cap - used > 0 ? cap - used : 0);
    } catch (_) {
      // The switch simply stays off; a normal booking still works.
    }
  }

  @override
  void dispose() {
    _reasonController.dispose();
    _urgentController.dispose();
    super.dispose();
  }

  void _continueToPayment() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PaymentScreen(
          user: widget.user,
          doctor: widget.doctor,
          slot: widget.slot,
          reason: _reasonController.text.trim(),
          urgent: _urgent,
          urgentReason: _urgentController.text.trim(),
          online: _mode == VisitMode.online,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final dateFormat = DateFormat.yMMMEd(l.localeName);
    final timeFormat = DateFormat.jm(l.localeName);

    if (_clinicOpen == false) {
      return Scaffold(
        appBar: AppBar(title: Text(l.confirmBookingTitle)),
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.lock_outline,
                          color: Theme.of(context).colorScheme.error,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            l.bookingBlockedTitle,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(l.bookingBlockedBody),
                    const SizedBox(height: 16),
                    Text(l.drName(widget.doctor.name)),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(l.confirmBookingTitle)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l.drName(widget.doctor.name),
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 6),
                        Text(specialtyLabel(widget.doctor.specialty, l)),
                        const SizedBox(height: 10),
                        ModeChip(isOnline: _mode == VisitMode.online),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            const Icon(Icons.calendar_month_outlined),
                            const SizedBox(width: 8),
                            Text(dateFormat.format(widget.slot.startTime)),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const Icon(Icons.schedule_outlined),
                            const SizedBox(width: 8),
                            Text(
                              '${timeFormat.format(widget.slot.startTime)} – '
                              '${timeFormat.format(widget.slot.endTime)}',
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const Icon(Icons.payments_outlined),
                            const SizedBox(width: 8),
                            Text(
                              l.egp(
                                (_urgent
                                        ? widget.doctor.effectiveUrgentFee
                                        : widget.doctor.consultationFee)
                                    .toStringAsFixed(0),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                if (BookingMode.canChoose(slotIsOnline: widget.slot.isOnline))
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l.visitModeTitle,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            l.visitModeHint,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          const SizedBox(height: 12),
                          SegmentedButton<VisitMode>(
                            segments: [
                              ButtonSegment<VisitMode>(
                                value: VisitMode.clinic,
                                icon: const Icon(Icons.local_hospital_outlined),
                                label: Text(l.visitInClinic),
                              ),
                              ButtonSegment<VisitMode>(
                                value: VisitMode.online,
                                icon: const Icon(Icons.videocam_outlined),
                                label: Text(l.onlineConsultation),
                              ),
                            ],
                            selected: {_mode},
                            onSelectionChanged: (values) =>
                                setState(() => _mode = values.first),
                          ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 24),
                CustomTextField(
                  controller: _reasonController,
                  label: l.reasonForVisit,
                  hint: l.reasonHint,
                  icon: Icons.notes_outlined,
                  maxLines: 4,
                  textInputAction: TextInputAction.done,
                  validator: (value) =>
                      Validators.requiredField(value, l.reasonForVisit, l),
                ),
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          value: _urgent,
                          onChanged: _urgentLeft > 0
                              ? (value) => setState(() => _urgent = value)
                              : null,
                          title: Text(l.urgentVisit),
                          subtitle: Text(
                            _urgentLeft > 0
                                ? l.urgentLeftToday(_urgentLeft)
                                : l.urgentNoneLeft,
                          ),
                        ),
                        if (_urgent) ...[
                          CustomTextField(
                            controller: _urgentController,
                            label: l.urgentReason,
                            hint: l.urgentReasonHint,
                            icon: Icons.priority_high,
                            maxLines: 2,
                            textInputAction: TextInputAction.done,
                            validator: (value) => Validators.requiredField(
                              value,
                              l.urgentReason,
                              l,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            l.urgentHint,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          const SizedBox(height: 8),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  _mode == VisitMode.online
                      ? l.onlineFeeNote
                      : l.nextPaymentNote,
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: _continueToPayment,
                  child: Text(l.continueToPayment),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
