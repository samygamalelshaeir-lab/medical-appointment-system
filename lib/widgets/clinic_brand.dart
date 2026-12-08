import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../models/clinic_model.dart';
import '../services/firestore_service.dart';
import '../utils/entry_link.dart';
import '../utils/specialty_labels.dart';
import 'language_toggle.dart';
import 'state_widgets.dart';

/// Whether the app is showing Arabic, which picks the clinic's Arabic name.
bool showingArabic(BuildContext context) =>
    Localizations.localeOf(context).languageCode == 'ar';

/// A clinic's logo, or a hospital icon when it has none.
class ClinicLogoAvatar extends StatelessWidget {
  final ClinicModel clinic;
  final double radius;

  const ClinicLogoAvatar({super.key, required this.clinic, this.radius = 20});

  @override
  Widget build(BuildContext context) {
    final bytes = clinic.logoBytes;
    return CircleAvatar(
      radius: radius,
      backgroundColor: Theme.of(context).colorScheme.primaryContainer,
      backgroundImage: bytes == null ? null : MemoryImage(bytes),
      child: bytes == null
          ? Icon(Icons.local_hospital_outlined, size: radius)
          : null,
    );
  }
}

/// The clinic's logo and name, sized to sit in an app bar.
class ClinicBrandTitle extends StatelessWidget {
  final ClinicModel clinic;

  const ClinicBrandTitle({super.key, required this.clinic});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ClinicLogoAvatar(clinic: clinic, radius: 18),
        const SizedBox(width: 10),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                clinic.displayName(showingArabic(context)),
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              if (clinic.address.isNotEmpty)
                Text(
                  clinic.address,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall,
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The clinic card a patient sees above the doctors of that clinic.
class ClinicHeaderCard extends StatelessWidget {
  final ClinicModel clinic;

  const ClinicHeaderCard({super.key, required this.clinic});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                ClinicLogoAvatar(clinic: clinic, radius: 28),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        clinic.displayName(showingArabic(context)),
                        style: theme.textTheme.titleLarge,
                      ),
                      const SizedBox(height: 2),
                      Text(specialtyLabel(clinic.specialty, l)),
                    ],
                  ),
                ),
              ],
            ),
            if (clinic.address.isNotEmpty) ...[
              const SizedBox(height: 12),
              _InfoRow(icon: Icons.place_outlined, text: clinic.address),
            ],
            if (clinic.phone.isNotEmpty)
              _InfoRow(icon: Icons.call_outlined, text: clinic.phone),
            if (clinic.hours.isNotEmpty)
              _InfoRow(icon: Icons.schedule, text: clinic.hours),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String text;

  const _InfoRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        children: [
          Icon(icon, size: 18),
          const SizedBox(width: 8),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}

/// The services a clinic offers, with their prices.
class ClinicServicesCard extends StatelessWidget {
  final ClinicModel clinic;

  const ClinicServicesCard({super.key, required this.clinic});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final arabic = showingArabic(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l.clinicServicesTitle,
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 12),
        Card(
          child: Column(
            children: clinic.services.map((service) {
              return ListTile(
                dense: true,
                title: Text(service.label(arabic)),
                trailing: Text(
                  service.price > 0
                      ? l.egp(service.price.toStringAsFixed(0))
                      : l.notAddedYet,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}

/// Builds the patient screens for the clinic named in the entry link.
///
/// With no `?clinic=` in the address the builder gets null and the app runs
/// exactly as it did before clinics existed. With a link it gets the clinic,
/// and a link to a clinic that is missing or switched off explains itself
/// instead of showing the whole directory.
class ClinicEntryBuilder extends StatefulWidget {
  final Widget Function(BuildContext context, ClinicModel? clinic) builder;

  const ClinicEntryBuilder({super.key, required this.builder});

  @override
  State<ClinicEntryBuilder> createState() => _ClinicEntryBuilderState();
}

class _ClinicEntryBuilderState extends State<ClinicEntryBuilder> {
  // Created once: a new stream on every rebuild would resubscribe forever.
  late final Stream<ClinicModel?>? _clinic = EntryLink.clinicId == null
      ? null
      : FirestoreService().clinicStream(EntryLink.clinicId!);

  @override
  Widget build(BuildContext context) {
    final stream = _clinic;
    if (stream == null) return widget.builder(context, null);

    return StreamBuilder<ClinicModel?>(
      stream: stream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: LoadingView());
        }
        final clinic = snapshot.data;
        if (clinic == null || !clinic.active) {
          return const ClinicUnavailableScreen();
        }
        return widget.builder(context, clinic);
      },
    );
  }
}

/// Shown when a clinic link points at a clinic that is gone or switched off.
class ClinicUnavailableScreen extends StatelessWidget {
  const ClinicUnavailableScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l.appTitle),
        actions: const [LanguageToggle()],
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.link_off, size: 56),
              const SizedBox(height: 16),
              Text(
                l.clinicUnavailableTitle,
                style: Theme.of(context).textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(l.clinicUnavailableBody, textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }
}
