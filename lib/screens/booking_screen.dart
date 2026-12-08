import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../models/doctor_model.dart';
import '../models/time_slot_model.dart';
import '../models/user_model.dart';
import '../utils/specialty_labels.dart';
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

  @override
  void dispose() {
    _reasonController.dispose();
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
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final dateFormat = DateFormat.yMMMEd(l.localeName);
    final timeFormat = DateFormat.jm(l.localeName);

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
                        ModeChip(isOnline: widget.slot.isOnline),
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
                                widget.doctor.consultationFee.toStringAsFixed(0),
                              ),
                            ),
                          ],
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
                Text(
                  widget.slot.isOnline ? l.onlineFeeNote : l.nextPaymentNote,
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
