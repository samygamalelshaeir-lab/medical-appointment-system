import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/gen/app_localizations.dart';
import '../models/clinic_model.dart';
import '../services/firestore_service.dart';
import '../utils/entry_link.dart';
import '../utils/error_messages.dart';
import '../utils/specialty_labels.dart';
import '../widgets/clinic_brand.dart';
import '../widgets/state_widgets.dart';
import 'clinic_edit_screen.dart';

/// The owner's list of clinics: add one, edit one, copy its link, switch it
/// off, or delete it.
///
/// Adding a clinic here is the whole job of selling the app to a clinic: no
/// code change and no rebuild, and the clinic's link works as soon as it is
/// saved.
class AdminClinicsScreen extends StatefulWidget {
  const AdminClinicsScreen({super.key});

  @override
  State<AdminClinicsScreen> createState() => _AdminClinicsScreenState();
}

class _AdminClinicsScreenState extends State<AdminClinicsScreen> {
  final _service = FirestoreService();
  late final Stream<List<ClinicModel>> _clinics = _service.clinicsStream();

  Future<void> _openEditor([ClinicModel? clinic]) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ClinicEditScreen(clinic: clinic)),
    );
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

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final arabic = showingArabic(context);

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

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            itemCount: clinics.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final clinic = clinics[index];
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
                      Text(
                        EntryLink.linkFor(clinic.id),
                        style: Theme.of(context).textTheme.bodySmall,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: l.copyLink,
                        onPressed: () => _copyLink(clinic),
                        icon: const Icon(Icons.link),
                      ),
                      IconButton(
                        tooltip: l.delete,
                        onPressed: () => _delete(clinic),
                        icon: const Icon(Icons.delete_outline),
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
