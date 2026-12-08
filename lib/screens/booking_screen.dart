import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/doctor_model.dart';
import '../models/time_slot_model.dart';
import '../models/user_model.dart';
import '../services/firestore_service.dart';
import '../utils/validators.dart';
import '../widgets/custom_text_field.dart';
import '../utils/error_messages.dart';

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
  final _service = FirestoreService();
  bool _isLoading = false;

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _confirmBooking() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    try {
      await _service.bookAppointment(
        patient: widget.user,
        doctor: widget.doctor,
        slot: widget.slot,
        reason: _reasonController.text,
      );
      if (!mounted) return;

      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Appointment booked'),
          content: const Text(
            'Your appointment was confirmed. You can view or cancel it from My Appointments.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      if (!mounted) return;
      Navigator.popUntil(context, (route) => route.isFirst);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(friendlyError(e))),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('EEE, d MMM yyyy');
    final timeFormat = DateFormat('h:mm a');

    return Scaffold(
      appBar: AppBar(title: const Text('Confirm booking')),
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
                          'Dr. ${widget.doctor.name}',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 6),
                        Text(widget.doctor.specialty),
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
                              '${timeFormat.format(widget.slot.startTime)} – ${timeFormat.format(widget.slot.endTime)}',
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const Icon(Icons.payments_outlined),
                            const SizedBox(width: 8),
                            Text(
                              '${widget.doctor.consultationFee.toStringAsFixed(0)} EGP',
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
                  label: 'Reason for visit',
                  hint: 'Briefly describe your symptoms or visit reason',
                  icon: Icons.notes_outlined,
                  maxLines: 4,
                  textInputAction: TextInputAction.done,
                  validator: (value) =>
                      Validators.requiredField(value, 'Reason for visit'),
                ),
                const SizedBox(height: 16),
                const Text(
                  'The selected slot is checked again inside a Firestore transaction before booking, so it cannot be double-booked.',
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: _isLoading ? null : _confirmBooking,
                  child: _isLoading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Confirm booking'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
