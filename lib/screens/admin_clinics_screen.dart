import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../models/clinic_model.dart';
import '../services/firestore_service.dart';
import '../utils/entry_link.dart';
import '../utils/error_messages.dart';
import '../utils/specialty_labels.dart';
import '../utils/subscription.dart';
import '../widgets/clinic_brand.dart';
import '../widgets/state_widgets.dart';
import 'clinic_edit_screen.dart';

/// What the owner can do to one clinic from its row.
enum _ClinicAction { renew, end, copyLink, delete }

/// The owner's list of clinics: add one, edit one, copy its link, switch it
/// off, delete it, and run its subscription.
///
/// The subscription is one paid month per clinic. The owner gives a clinic its
/// month here when the clinic's Vodafone Cash transfer arrives, and the app
/// stops taking bookings on its own when the month runs out. The end date is
/// written only by this screen, and the security rules refuse the same write
/// from any other account, so a clinic can never extend itself.
class AdminClinicsScreen extends StatefulWidget {
  /// The service this screen reads and writes through. The app leaves it
  /// empty; a test passes its own so it can show clinics without Firestore.
  final FirestoreService? service;

  const AdminClinicsScreen({super.key, this.service});

  @override
  State<AdminClinicsScreen> createState() => _AdminClinicsScreenState();
}

class _AdminClinicsScreenState extends State<AdminClinicsScreen> {
  late final FirestoreService _service = widget.service ?? FirestoreService();
  late final Stream<List<ClinicModel>> _clinics = _service.clinicsStream();

  Future<void> _openEditor([ClinicModel? clinic]) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ClinicEditScreen(clinic: clinic)),
    );
  }

  Future<void> _run(_ClinicAction action, ClinicModel clinic) async {
    switch (action) {
      case _ClinicAction.renew:
        await _renew(clinic);
      case _ClinicAction.end:
        await _end(clinic);
      case _ClinicAction.copyLink:
        await _copyLink(clinic);
      case _ClinicAction.delete:
        await _delete(clinic);
    }
  }

  Future<void> _renew(ClinicModel clinic) async {
    final l = AppLocalizations.of(context);
    final dateFormat = DateFormat.yMMMEd(l.localeName);
    try {
      final end = await _service.renewClinicSubscription(clinic);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l.subscriptionRenewed(dateFormat.format(end)))),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(friendlyError(e, l))),
      );
    }
  }

  Future<void> _end(ClinicModel clinic) async {
    final l = AppLocalizations.of(context);
    final arabic = showingArabic(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l.endSubscriptionQ(clinic.displayName(arabic))),
        content: Text(l.endSubscriptionBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(l.endSubscription),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await _service.endClinicSubscription(clinic.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l.subscriptionEndedSnack)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(friendlyError(e, l))),
      );
    }
  }

  Future<void> _copyLink(ClinicModel clinic) async {
    final l = AppLocalizations.of(context);
    await Clipboard.setData(ClipboardData(text: EntryLink.linkFor(clinic.id)));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l.linkCopied)),
    );
  }

  Future<void> _delete(ClinicModel clinic) async {
    final l = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l.deleteClinicQ),
        content: Text(l.deleteClinicBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(l.delete),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await _service.deleteClinic(clinic.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l.clinicDeleted)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(friendlyError(e, l))),
      );
    }
  }

  /// Clinics that need attention come first: out of time, then almost out of
  /// time, then the ones still running.
  int _urgency(ClinicModel clinic, DateTime now) {
    switch (clinic.subscriptionStateAt(now)) {
      case SubscriptionState.ended:
        return 0;
      case SubscriptionState.endingSoon:
        return 1;
      case SubscriptionState.active:
        return 2;
      case SubscriptionState.notSet:
        return 3;
    }
  }

  String _statusText(
    AppLocalizations l,
    ClinicModel clinic,
    DateTime now,
    DateFormat dateFormat,
  ) {
    final end = clinic.subscriptionEndsAt;
    switch (clinic.subscriptionStateAt(now)) {
      case SubscriptionState.notSet:
        return l.subscriptionNotSet;
      case SubscriptionState.ended:
        return l.subscriptionEndedOn(dateFormat.format(end!));
      case SubscriptionState.endingSoon:
        return l.subscriptionEndsIn(
          clinic.daysLeftAt(now),
          dateFormat.format(end!),
        );
      case SubscriptionState.active:
        return l.subscriptionActiveUntil(dateFormat.format(end!));
    }
  }

  Color _statusColor(BuildContext context, SubscriptionState state) {
    final colors = Theme.of(context).colorScheme;
    switch (state) {
      case SubscriptionState.ended:
        return colors.error;
      case SubscriptionState.endingSoon:
        return Colors.orange.shade800;
      case SubscriptionState.active:
        return Colors.green.shade700;
      case SubscriptionState.notSet:
        return colors.outline;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final arabic = showingArabic(context);
    final now = DateTime.now();
    final dateFormat = DateFormat.yMMMEd(l.localeName);

    return Scaffold(
      appBar: AppBar(title: Text(l.clinicsTitle)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(),
        icon: const Icon(Icons.add),
        label: Text(l.addClinic),
      ),
      body: StreamBuilder<List<ClinicModel>>(
        stream: _clinics,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingView();
          }
          if (snapshot.hasError) {
            return ErrorView(
              message: l.couldNotLoadClinics(
                friendlyError(snapshot.error!, l),
              ),
            );
          }

          final clinics = snapshot.data ?? [];
          if (clinics.isEmpty) {
            return EmptyView(
              message: l.noClinicsYet,
              icon: Icons.local_hospital_outlined,
            );
          }

          final sorted = [...clinics]
            ..sort((a, b) {
              final byUrgency = _urgency(a, now).compareTo(_urgency(b, now));
              if (byUrgency != 0) return byUrgency;
              return a.name.toLowerCase().compareTo(b.name.toLowerCase());
            });
          final expired = sorted
              .where((clinic) =>
                  clinic.subscriptionStateAt(now) == SubscriptionState.ended)
              .length;
          final ending = sorted
              .where((clinic) =>
                  clinic.subscriptionStateAt(now) ==
                  SubscriptionState.endingSoon)
              .length;

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            itemCount: sorted.length + 1,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              if (index == 0) {
                if (expired == 0 && ending == 0) {
                  return const SizedBox.shrink();
                }
                return _SubscriptionSummary(expired: expired, ending: ending);
              }
              final clinic = sorted[index - 1];
              final state = clinic.subscriptionStateAt(now);
              return Card(
                child: ListTile(
                  onTap: () => _openEditor(clinic),
                  contentPadding: const EdgeInsets.all(14),
                  leading: ClinicLogoAvatar(clinic: clinic, radius: 24),
                  title: Row(
                    children: [
                      Flexible(
                        child: Text(
                          clinic.displayName(arabic),
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      if (!clinic.active) ...[
                        const SizedBox(width: 8),
                        Chip(
                          label: Text(l.inactiveClinic),
                          visualDensity: VisualDensity.compact,
                        ),
                      ],
                    ],
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 4),
                      Text(specialtyLabel(clinic.specialty, l)),
                      const SizedBox(height: 4),
                      Text(
                        _statusText(l, clinic, now, dateFormat),
                        style: TextStyle(
                          color: _statusColor(context, state),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        EntryLink.linkFor(clinic.id),
                        style: Theme.of(context).textTheme.bodySmall,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                  trailing: PopupMenuButton<_ClinicAction>(
                    tooltip: MaterialLocalizations.of(context).showMenuTooltip,
                    onSelected: (action) => _run(action, clinic),
                    itemBuilder: (context) => [
                      PopupMenuItem(
                        value: _ClinicAction.renew,
                        child: ListTile(
                          leading: const Icon(Icons.autorenew),
                          title: Text(l.renewThirtyDays),
                        ),
                      ),
                      if (state != SubscriptionState.ended)
                        PopupMenuItem(
                          value: _ClinicAction.end,
                          child: ListTile(
                            leading: const Icon(Icons.pause_circle_outline),
                            title: Text(l.endSubscription),
                          ),
                        ),
                      PopupMenuItem(
                        value: _ClinicAction.copyLink,
                        child: ListTile(
                          leading: const Icon(Icons.link),
                          title: Text(l.copyLink),
                        ),
                      ),
                      PopupMenuItem(
                        value: _ClinicAction.delete,
                        child: ListTile(
                          leading: const Icon(Icons.delete_outline),
                          title: Text(l.delete),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

/// The two numbers the owner opens this screen to see.
class _SubscriptionSummary extends StatelessWidget {
  final int expired;
  final int ending;

  const _SubscriptionSummary({required this.expired, required this.ending});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;

    return Card(
      color: expired > 0 ? colors.errorContainer : null,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (expired > 0)
              Row(
                children: [
                  Icon(Icons.lock_outline, size: 20, color: colors.error),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l.subscriptionsExpiredSummary(expired),
                      style: TextStyle(
                        color: colors.onErrorContainer,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            if (expired > 0 && ending > 0) const SizedBox(height: 8),
            if (ending > 0)
              Row(
                children: [
                  Icon(Icons.schedule_outlined,
                      size: 20, color: Colors.orange.shade800),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l.subscriptionsEndingSummary(ending),
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
