import 'package:flutter/material.dart';

import '../models/doctor_model.dart';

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
        title: Text(
          'Dr. ${doctor.name}',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(doctor.specialty),
            if (doctor.clinicName.isNotEmpty) Text(doctor.clinicName),
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(Icons.star, size: 16, color: Colors.amber),
                const SizedBox(width: 4),
                Text(doctor.rating > 0 ? doctor.rating.toStringAsFixed(1) : 'New'),
                const SizedBox(width: 12),
                const Icon(Icons.payments_outlined, size: 16),
                const SizedBox(width: 4),
                Text('${doctor.consultationFee.toStringAsFixed(0)} EGP'),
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
