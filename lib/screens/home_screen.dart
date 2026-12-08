import 'package:flutter/material.dart';

import '../models/doctor_model.dart';
import '../models/user_model.dart';
import '../services/firestore_service.dart';
import '../utils/constants.dart';
import '../widgets/doctor_card.dart';
import '../widgets/state_widgets.dart';
import 'doctor_details_screen.dart';
import 'doctors_list_screen.dart';
import '../utils/error_messages.dart';

class HomeScreen extends StatelessWidget {
  final UserModel user;

  const HomeScreen({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    final service = FirestoreService();

    return Scaffold(
      appBar: AppBar(title: const Text('Medical Appointments')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Hello, ${user.name}',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 6),
          const Text('Find a doctor and book an available appointment.'),
          const SizedBox(height: 20),
          TextField(
            readOnly: true,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => DoctorsListScreen(user: user),
                ),
              );
            },
            decoration: const InputDecoration(
              hintText: 'Search doctors or specialties',
              prefixIcon: Icon(Icons.search),
            ),
          ),
          const SizedBox(height: 28),
          Text(
            'Specialties',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: AppConstants.specialties.map((specialty) {
              return ActionChip(
                label: Text(specialty),
                avatar: const Icon(Icons.medical_services_outlined, size: 18),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => DoctorsListScreen(
                        user: user,
                        initialSpecialty: specialty,
                      ),
                    ),
                  );
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 28),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Featured doctors',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              TextButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => DoctorsListScreen(user: user),
                    ),
                  );
                },
                child: const Text('See all'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          StreamBuilder<List<DoctorModel>>(
            stream: service.doctorsStream(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Padding(
                  padding: EdgeInsets.all(24),
                  child: LoadingView(),
                );
              }
              if (snapshot.hasError) {
                return ErrorView(message: 'Could not load doctors: ${friendlyError(snapshot.error!)}');
              }

              final doctors = (snapshot.data ?? []).take(5).toList();
              if (doctors.isEmpty) {
                return const EmptyView(
                  message: 'No doctors are registered yet. Register a doctor account to add availability.',
                  icon: Icons.medical_services_outlined,
                );
              }

              return Column(
                children: doctors.map((doctor) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: DoctorCard(
                      doctor: doctor,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => DoctorDetailsScreen(
                              user: user,
                              doctor: doctor,
                            ),
                          ),
                        );
                      },
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}
