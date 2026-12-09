import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../models/doctor_model.dart';
import '../models/user_model.dart';
import '../models/waiting_entry_model.dart';
import '../services/firestore_service.dart';
import '../utils/error_messages.dart';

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
                else if (entry.isOffered)
                  Text(
                    l.slotOfferBody(
                      widget.doctor.name,
                      _format(entry.offerStart),
                    ),
                    style: theme.textTheme.bodyMedium,
                  )
                else
                  StreamBuilder<List<WaitingEntryModel>>(
                    stream: _service.doctorWaitingEntries(widget.doctor.uid),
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

/// The doctor's line for the day, in the order patients joined it.
class DoctorWaitingListSection extends StatelessWidget {
  final String doctorId;

  const DoctorWaitingListSection({super.key, required this.doctorId});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final service = FirestoreService();

    return StreamBuilder<List<WaitingEntryModel>>(
      stream: service.doctorWaitingEntries(doctorId),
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
                    Text('${entries.length}'),
                  ],
                ),
                const SizedBox(height: 8),
                if (entries.isEmpty)
                  Text(l.noOneWaiting)
                else
                  ...entries.asMap().entries.map((pair) {
                    final position = pair.key + 1;
                    final entry = pair.value;
                    return ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        radius: 16,
                        child: Text('$position'),
                      ),
                      title: Text(entry.patientName),
                      subtitle: entry.isOffered
                          ? Text(
                              l.waitingOffered,
                              style:
                                  TextStyle(color: theme.colorScheme.primary),
                            )
                          : Text(l.waitingList),
                    );
                  }),
              ],
            ),
          ),
        );
      },
    );
  }
}
