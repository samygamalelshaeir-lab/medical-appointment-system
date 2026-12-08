import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../models/doctor_model.dart';
import '../models/user_model.dart';
import '../services/firestore_service.dart';
import '../utils/constants.dart';
import '../utils/error_messages.dart';
import '../utils/specialty_labels.dart';
import '../widgets/doctor_card.dart';
import '../widgets/language_toggle.dart';
import '../widgets/state_widgets.dart';
import 'doctor_details_screen.dart';
import 'doctors_list_screen.dart';

class HomeScreen extends StatelessWidget {
  final UserModel user;

  const HomeScreen({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final service = FirestoreService();

    return Scaffold(
      appBar: AppBar(
        title: Text(l.appTitle),
        actions: const [LanguageToggle()],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            l.helloName(user.name),
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 6),
          Text(l.homeSubtitle),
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
            decoration: InputDecoration(
              hintText: l.searchDoctorsHint,
              prefixIcon: const Icon(Icons.search),
            ),
          ),
          const SizedBox(height: 28),
          Text(
            l.specialties,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: AppConstants.specialties.map((specialty) {
              return ActionChip(
                label: Text(specialtyLabel(specialty, l)),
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
                l.featuredDoctors,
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
                child: Text(l.seeAll),
              ),
            ],
          ),
          const SizedBox(height: 8),
          StreamBuilder<List<DoctorModel>>(
            stream: service.doctorsStream(verifiedOnly: user.isPatient),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Padding(
                  padding: EdgeInsets.all(24),
                  child: LoadingView(),
                );
              }
              if (snapshot.hasError) {
                return ErrorView(
                  message: l.couldNotLoadDoctors(
                    friendlyError(snapshot.error!, l),
                  ),
                );
              }

              final doctors = (snapshot.data ?? []).take(5).toList();
              if (doctors.isEmpty) {
                return EmptyView(
                  message: l.noDoctorsYet,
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
