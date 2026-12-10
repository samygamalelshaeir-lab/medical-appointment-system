import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../models/doctor_model.dart';
import '../models/user_model.dart';
import '../models/waiting_entry_model.dart';
import '../services/firestore_service.dart';
import '../utils/constants.dart';
import '../utils/error_messages.dart';
import '../utils/waiting_offer.dart';

/// One line telling the patient how long they have to answer [entry]'s offer.
String _offerDeadlineLine(WaitingEntryModel entry, AppLocalizations l) {
  final deadline = WaitingOffer.deadlineOf(entry);
  if (deadline == null || !deadline.isAfter(DateTime.now())) {
    return l.offerLapsed;
  }
  return l.offerAcceptsBy(DateFormat.jm(l.localeName).format(deadline));
}

/// The patient's side of one doctor's waiting list: join, see your place in
/// the line, and take a slot the moment one is freed for you.
class JoinWaitingListCard extends StatefulWidget {
  final UserModel user;
  final DoctorModel doctor;

  const JoinWaitingListCard({
    super.key,
    required this.user,
    required this.doctor,
  });

  @override
  State<JoinWaitingListCard> createState() => _JoinWaitingListCardState();
}

class _JoinWaitingListCardState extends State<JoinWaitingListCard> {
  final _service = FirestoreService();
  bool _isBusy = false;

  Future<void> _join() async {
    final l = AppLocalizations.of(context);
    setState(() => _isBusy = true);
    try {
      await _service.joinWaitingList(
          patient: widget.user, doctor: widget.doctor);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l.joinedWaitingList)),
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

  Future<void> _leave(WaitingEntryModel entry) async {
    final l = AppLocalizations.of(context);
    setState(() => _isBusy = true);
    try {
      await _service.leaveWaitingList(entry);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l.leftWaitingList)),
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
    final theme = Theme.of(context);

    return StreamBuilder<List<WaitingEntryModel>>(
      stream: _service.myWaitingEntries(widget.user.uid),
      builder: (context, snapshot) {
        final mine = (snapshot.data ?? [])
            .where((entry) =>
                entry.doctorId == widget.doctor.uid && entry.isActive)
            .toList();
        final entry = mine.isEmpty ? null : mine.first;

        return Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.hourglass_bottom,
                        color: theme.colorScheme.primary),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        l.waitingList,
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (entry == null)
                  Text(l.joinWaitingListHint)
                else if (entry.isOffered) ...[
                  Text(
                    l.slotOfferBody(
                      widget.doctor.name,
                      _format(entry.offerStart),
                    ),
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _offerDeadlineLine(entry, l),
                    style: theme.textTheme.bodySmall,
                  ),
                ] else
                  StreamBuilder<List<WaitingEntryModel>>(
                    stream: _service.doctorWaitingList(widget.doctor.uid),
                    builder: (context, line) {
                      final waiting =
                          (line.data ?? []).where((e) => e.isWaiting).toList();
                      final index = waiting.indexWhere((e) => e.id == entry.id);
                      final position = index < 0 ? 1 : index + 1;
                      return Text(l.waitingPosition(position));
                    },
                  ),
                const SizedBox(height: 14),
                if (entry == null)
                  FilledButton.icon(
                    onPressed: _isBusy ? null : _join,
                    icon: const Icon(Icons.playlist_add),
                    label: Text(l.joinWaitingList),
                  )
                else
                  OutlinedButton.icon(
                    onPressed: _isBusy ? null : () => _leave(entry),
                    icon: const Icon(Icons.logout),
                    label: Text(l.leaveWaitingList),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _format(DateTime? time) {
    if (time == null) return '';
    final l = AppLocalizations.of(context);
    return DateFormat.yMMMEd(l.localeName).add_jm().format(time);
  }
}

/// The patient's home: every slot offered to them right now, and the lists
/// they are standing in.
class WaitingListSummary extends StatefulWidget {
  final UserModel user;

  const WaitingListSummary({super.key, required this.user});

  @override
  State<WaitingListSummary> createState() => _WaitingListSummaryState();
}

class _WaitingListSummaryState extends State<WaitingListSummary> {
  final _service = FirestoreService();
  bool _isBusy = false;

  Future<void> _take(WaitingEntryModel entry) async {
    final l = AppLocalizations.of(context);
    setState(() => _isBusy = true);
    try {
      await _service.acceptWaitingOfferById(patient: widget.user, entry: entry);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l.slotTaken)),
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

  Future<void> _decline(WaitingEntryModel entry) async {
    final l = AppLocalizations.of(context);
    setState(() => _isBusy = true);
    try {
      await _service.declineWaitingOffer(entry);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l.offerDeclined)),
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
    final theme = Theme.of(context);

    return StreamBuilder<List<WaitingEntryModel>>(
      stream: _service.myWaitingEntries(widget.user.uid),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                l.couldNotLoadWaitingList(
                  friendlyError(snapshot.error!, l),
                ),
              ),
            ),
          );
        }
        final active = (snapshot.data ?? []).where((e) => e.isActive).toList();
        if (active.isEmpty) return const SizedBox.shrink();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: active.map((entry) {
            if (!entry.isOffered) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Card(
                  child: ListTile(
                    leading: const Icon(Icons.hourglass_bottom),
                    title: Text(l.waitingForDoctor(entry.doctorName)),
                    subtitle: Text(l.waitingList),
                  ),
                ),
              );
            }
            final time = entry.offerStart == null
                ? ''
                : DateFormat.yMMMEd(l.localeName)
                    .add_jm()
                    .format(entry.offerStart!);
            final open = WaitingOffer.isOpen(entry, DateTime.now());
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Card(
                color: theme.colorScheme.primaryContainer,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l.slotOfferTitle,
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 6),
                      Text(l.slotOfferBody(entry.doctorName, time)),
                      const SizedBox(height: 4),
                      Text(
                        _offerDeadlineLine(entry, l),
                        style: theme.textTheme.bodySmall,
                      ),
                      if (open) ...[
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            FilledButton(
                              onPressed: _isBusy ? null : () => _take(entry),
                              child: Text(l.takeSlot),
                            ),
                            const SizedBox(width: 10),
                            TextButton(
                              onPressed: _isBusy ? null : () => _decline(entry),
                              child: Text(l.declineOffer),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }
}

/// The doctor's line: who is waiting, who holds an offer and until when, the
/// outcome of the last offers, and the clinic's override on an open offer.
class DoctorWaitingListSection extends StatefulWidget {
  final String doctorId;

  const DoctorWaitingListSection({super.key, required this.doctorId});

  @override
  State<DoctorWaitingListSection> createState() =>
      _DoctorWaitingListSectionState();
}

class _DoctorWaitingListSectionState extends State<DoctorWaitingListSection> {
  static const int _recentOutcomes = 3;
  static const Duration _sweepEvery = Duration(minutes: 1);

  final _service = FirestoreService();
  Timer? _sweep;
  bool _isBusy = false;

  @override
  void initState() {
    super.initState();
    _expireDueOffers();
    _sweep = Timer.periodic(_sweepEvery, (_) => _expireDueOffers());
  }

  @override
  void dispose() {
    _sweep?.cancel();
    super.dispose();
  }

  /// Closes the offers that ran out of time, so the slot moves on to the next
  /// patient even when nobody answered.
  Future<void> _expireDueOffers() async {
    try {
      await _service.expireDueOffers(widget.doctorId);
    } catch (_) {
      // The list keeps showing the offer as open until the next sweep.
    }
  }

  Future<void> _override(
    Future<void> Function() action,
    String done,
  ) async {
    final l = AppLocalizations.of(context);
    setState(() => _isBusy = true);
    try {
      await action();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(done)),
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

  String _outcome(WaitingEntryModel entry, AppLocalizations l) {
    switch (entry.status) {
      case AppConstants.waitingStatusBooked:
        return l.waitingOutcomeBooked;
      case AppConstants.waitingStatusDeclined:
        return l.waitingOutcomeDeclined;
      case AppConstants.waitingStatusExpired:
        return l.waitingOutcomeExpired;
      default:
        return l.waitingOutcomeCancelled;
    }
  }

  IconData _outcomeIcon(String status) {
    switch (status) {
      case AppConstants.waitingStatusBooked:
        return Icons.check_circle_outline;
      case AppConstants.waitingStatusDeclined:
        return Icons.cancel_outlined;
      case AppConstants.waitingStatusExpired:
        return Icons.timer_off_outlined;
      default:
        return Icons.logout;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final timeFormat = DateFormat.jm(l.localeName);

    return StreamBuilder<List<WaitingEntryModel>>(
      stream: _service.doctorWaitingList(widget.doctorId),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                l.couldNotLoadWaitingList(
                  friendlyError(snapshot.error!, l),
                ),
              ),
            ),
          );
        }
        final entries = snapshot.data ?? [];
        final line = entries.where((entry) => entry.isActive).toList();
        final outcomes = entries
            .where((entry) => !entry.isActive)
            .toList()
            .reversed
            .take(_recentOutcomes)
            .toList();

        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.people_alt_outlined,
                        color: theme.colorScheme.primary),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        l.doctorWaitingList,
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                    Text('${line.length}'),
                  ],
                ),
                const SizedBox(height: 8),
                if (line.isEmpty)
                  Text(l.noOneWaiting)
                else
                  ...line.asMap().entries.map((pair) {
                    final position = pair.key + 1;
                    final entry = pair.value;
                    final deadline = WaitingOffer.deadlineOf(entry);
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: CircleAvatar(
                            radius: 16,
                            child: Text('$position'),
                          ),
                          title: Text(entry.patientName),
                          subtitle: Text(
                            entry.isOffered
                                ? (deadline == null
                                    ? l.waitingOffered
                                    : l.waitingOfferUntil(
                                        timeFormat.format(deadline)))
                                : l.waitingList,
                            style: entry.isOffered
                                ? TextStyle(color: theme.colorScheme.primary)
                                : null,
                          ),
                        ),
                        if (entry.isOffered)
                          Padding(
                            padding: const EdgeInsets.only(left: 48),
                            child: Wrap(
                              spacing: 8,
                              children: [
                                TextButton(
                                  onPressed: _isBusy
                                      ? null
                                      : () => _override(
                                            () => _service
                                                .declineWaitingOffer(entry),
                                            l.offerPassedToNext,
                                          ),
                                  child: Text(l.passOfferOn),
                                ),
                                TextButton(
                                  onPressed: _isBusy
                                      ? null
                                      : () => _override(
                                            () =>
                                                _service.withdrawOffer(entry),
                                            l.offerWithdrawn,
                                          ),
                                  child: Text(l.withdrawOffer),
                                ),
                              ],
                            ),
                          ),
                      ],
                    );
                  }),
                if (outcomes.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    l.waitingOutcomesTitle,
                    style: theme.textTheme.labelLarge,
                  ),
                  ...outcomes.map((entry) {
                    return ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(_outcomeIcon(entry.status), size: 20),
                      title: Text(entry.patientName),
                      subtitle: Text(_outcome(entry, l)),
                    );
                  }),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
