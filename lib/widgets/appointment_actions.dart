import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/gen/app_localizations.dart';
import '../models/appointment_model.dart';
import '../services/firestore_service.dart';
import '../utils/constants.dart';
import '../utils/error_messages.dart';

/// Accept / reject buttons for a booking that is waiting for the doctor.
///
/// Rejecting also cancels the appointment and frees the slot, so the patient
/// sees the rejection and the time becomes bookable again.
class ApprovalActions extends StatefulWidget {
  final AppointmentModel appointment;

  const ApprovalActions({super.key, required this.appointment});

  @override
  State<ApprovalActions> createState() => _ApprovalActionsState();
}

class _ApprovalActionsState extends State<ApprovalActions> {
  final _service = FirestoreService();
  bool _isBusy = false;

  Future<void> _decide(String approval) async {
    final l = AppLocalizations.of(context);
    final isAccept = approval == AppConstants.approvalAccepted;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(isAccept ? l.acceptQ : l.rejectQ),
        content: Text(isAccept ? l.acceptBody : l.rejectBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(isAccept ? l.accept : l.reject),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isBusy = true);
    try {
      await _service.setApproval(widget.appointment, approval);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isAccept ? l.bookingAccepted : l.bookingRejected),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(friendlyError(e, l))),
      );
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        FilledButton.icon(
          onPressed: _isBusy
              ? null
              : () => _decide(AppConstants.approvalAccepted),
          icon: const Icon(Icons.check_circle_outline),
          label: Text(l.accept),
        ),
        OutlinedButton.icon(
          onPressed: _isBusy
              ? null
              : () => _decide(AppConstants.approvalRejected),
          icon: const Icon(Icons.cancel_outlined),
          label: Text(l.reject),
        ),
      ],
    );
  }
}

/// The doctor records that the Vodafone Cash transfer arrived. The app itself
/// never takes the money.
class FeeReceivedButton extends StatefulWidget {
  final AppointmentModel appointment;

  const FeeReceivedButton({super.key, required this.appointment});

  @override
  State<FeeReceivedButton> createState() => _FeeReceivedButtonState();
}

class _FeeReceivedButtonState extends State<FeeReceivedButton> {
  bool _isBusy = false;

  Future<void> _confirm() async {
    final l = AppLocalizations.of(context);
    setState(() => _isBusy = true);
    try {
      await FirestoreService().setFeeReceived(widget.appointment, true);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l.feeReceivedDone)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(friendlyError(e, l))),
      );
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);

    return OutlinedButton.icon(
      onPressed: _isBusy ? null : _confirm,
      icon: const Icon(Icons.price_check),
      label: Text(l.confirmFeeReceived),
    );
  }
}

/// Opens the video room of an online consultation in the browser.
class JoinCallButton extends StatelessWidget {
  final String url;

  const JoinCallButton({super.key, required this.url});

  Future<void> _open(BuildContext context) async {
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final uri = Uri.tryParse(url);
    var opened = false;
    if (uri != null) {
      opened = await launchUrl(uri, webOnlyWindowName: '_blank');
    }
    if (!opened) {
      messenger.showSnackBar(SnackBar(content: Text(l.couldNotOpenLink)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);

    return FilledButton.icon(
      onPressed: () => _open(context),
      icon: const Icon(Icons.videocam),
      label: Text(l.joinVideoCall),
    );
  }
}
