import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../models/doctor_model.dart';
import '../utils/specialty_labels.dart';

class DoctorCard extends StatelessWidget {
  final DoctorModel doctor;
  final VoidCallback? onTap;

  const DoctorCard({
    super.key,
    required this.doctor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final initials = doctor.name.trim().isEmpty
        ? 'Dr'
        : doctor.name.trim().split(RegExp(r'\s+')).take(2).map((part) => part[0]).join();

    return Card(
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.all(16),
        leading: CircleAvatar(
          radius: 28,
          child: Text(initials.toUpperCase()),
        ),
        title: Row(
          children: [
            Flexible(
              child: Text(
                l.drName(doctor.name),
                style: const TextStyle(fontWeight: FontWeight.bold),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (doctor.isVerified) ...[
              const SizedBox(width: 6),
              Tooltip(
                message: l.verifiedBadge,
                child: const Icon(Icons.verified, size: 18, color: Colors.blue),
              ),
            ],
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(specialtyLabel(doctor.specialty, l)),
            if (doctor.clinicName.isNotEmpty) Text(doctor.clinicName),
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(Icons.star, size: 16, color: Colors.amber),
                const SizedBox(width: 4),
                Text(
                  doctor.rating > 0
                      ? doctor.rating.toStringAsFixed(1)
                      : l.newLabel,
                ),
                const SizedBox(width: 12),
                const Icon(Icons.payments_outlined, size: 16),
                const SizedBox(width: 4),
                Text(l.egp(doctor.consultationFee.toStringAsFixed(0))),
              ],
            ),
          ],
        ),
        trailing: Icon(
          doctor.isAvailable ? Icons.event_available : Icons.event_busy,
          color: doctor.isAvailable ? Colors.green : Colors.grey,
        ),
      ),
    );
  }
}
