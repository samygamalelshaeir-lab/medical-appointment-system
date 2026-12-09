import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../models/doctor_model.dart';
import '../models/time_slot_model.dart';
import '../models/user_model.dart';
import '../services/firestore_service.dart';
import '../utils/booking_mode.dart';
import '../utils/constants.dart';
import '../utils/payment_labels.dart';
import '../utils/error_messages.dart';
import '../utils/specialty_labels.dart';
import '../widgets/mode_chip.dart';
import '../widgets/whatsapp_confirm_button.dart';

/// Last step of a booking: the patient picks how they want to pay.
///
/// This is a demo checkout. It records the chosen method on the appointment
/// and charges nothing: no card, wallet or cash is taken. An online
/// consultation is paid directly to the doctor by Vodafone Cash outside the
/// app, and the doctor confirms that the transfer arrived.
class PaymentScreen extends StatefulWidget {
  final UserModel user;
  final DoctorModel doctor;
  final TimeSlotModel slot;
  final String reason;
  final bool urgent;
  final String urgentReason;

  /// True when the patient asked for an online consultation, whatever the
  /// slot's own type is.
  final bool online;

  const PaymentScreen({
    super.key,
    required this.user,
    required this.doctor,
    required this.slot,
    required this.reason,
    this.urgent = false,
    this.urgentReason = '',
    this.online = false,
  });

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  final _service = FirestoreService();
  String _method = AppConstants.paymentVodafoneCash;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    // An online consultation is paid to the doctor's Vodafone Cash number,
    // so cash at the clinic can never be the selected method for it.
    _method = BookingMode.paymentMethod(_mode, _method);
  }

  VisitMode get _mode =>
      widget.online ? VisitMode.online : VisitMode.clinic;

  Future<void> _submit() async {
    final l = AppLocalizations.of(context);
    setState(() => _isLoading = true);

    try {
      // Stand-in for the round trip a payment provider would take.
      await Future<void>.delayed(const Duration(milliseconds: 700));

      await _service.bookAppointment(
        patient: widget.user,
        doctor: widget.doctor,
        slot: widget.slot,
        reason: widget.reason,
        paymentMethod: _method,
        urgent: widget.urgent,
        urgentReason: widget.urgentReason,
        online: widget.online,
      );
      if (!mounted) return;

      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l.bookedTitle),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l.bookedBody(
                  widget.doctor.name,
                  paymentMethodLabelOf(l, _method),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                l.bookedWhen(
                  DateFormat.yMMMEd(l.localeName).format(widget.slot.startTime),
                  DateFormat.jm(l.localeName).format(widget.slot.startTime),
                ),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 12),
              WhatsAppConfirmButton(
                phone: widget.user.phone,
                doctorName: widget.doctor.name,
                when: widget.slot.startTime,
                fee: widget.urgent
                    ? widget.doctor.effectiveUrgentFee
                    : widget.doctor.consultationFee,
              ),
              if (widget.urgent) ...[
                const SizedBox(height: 8),
                Text(l.urgentPendingNote),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(l.ok),
            ),
          ],
        ),
      );
      if (!mounted) return;
      Navigator.popUntil(context, (route) => route.isFirst);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(friendlyError(e, l))),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Widget _methodTile({
    required String value,
    required IconData icon,
    required String title,
    required String subtitle,
    bool selectable = true,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final selected = _method == value;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: selectable && !_isLoading
            ? () => setState(() => _method = value)
            : null,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: selected ? scheme.primaryContainer : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? scheme.primary : scheme.outlineVariant,
              width: selected ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                color: selected ? scheme.primary : scheme.onSurfaceVariant,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(color: scheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              Icon(
                selected
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
                color: selected ? scheme.primary : scheme.outline,
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final dateFormat = DateFormat.yMMMEd(l.localeName);
    final timeFormat = DateFormat.jm(l.localeName);
    final fee = (widget.urgent
            ? widget.doctor.effectiveUrgentFee
            : widget.doctor.consultationFee)
        .toStringAsFixed(0);
    final scheme = Theme.of(context).colorScheme;
    final isOnline = widget.online;

    return Scaffold(
      appBar: AppBar(title: Text(l.paymentTitle)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: scheme.secondaryContainer,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, color: scheme.onSecondaryContainer),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        l.demoCheckoutBanner,
                        style: TextStyle(color: scheme.onSecondaryContainer),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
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
                      ModeChip(isOnline: isOnline),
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
                      const Divider(height: 28),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              widget.urgent
                                  ? l.urgentConsultationFee
                                  : l.consultationFee,
                            ),
                          ),
                          Text(l.egp(fee)),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              l.total,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                          Text(
                            l.egp(fee),
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                l.howToPay,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              if (isOnline)
                _methodTile(
                  value: AppConstants.paymentVodafoneCash,
                  icon: Icons.phone_android,
                  title: l.vodafoneCash,
                  subtitle: l.vodafoneCashSubtitle,
                  selectable: false,
                )
              else ...[
                _methodTile(
                  value: AppConstants.paymentVodafoneCash,
                  icon: Icons.phone_android,
                  title: l.vodafoneCash,
                  subtitle: l.vodafoneCashSubtitle,
                ),
                _methodTile(
                  value: AppConstants.paymentCashAtClinic,
                  icon: Icons.payments_outlined,
                  title: l.cashAtClinic,
                  subtitle: l.cashAtClinicSubtitle,
                ),
              ],
              const SizedBox(height: 4),
              Text(
                isOnline
                    ? '${l.onlineFeeNote} ${l.vodafoneDirectNote}'
                    : (_method == AppConstants.paymentVodafoneCash
                        ? l.vodafoneCashNote
                        : l.cashAtClinicNote),
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _isLoading ? null : _submit,
                child: _isLoading
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(l.confirmBookingPay(fee)),
              ),
              const SizedBox(height: 12),
              Text(
                l.transactionNote,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
