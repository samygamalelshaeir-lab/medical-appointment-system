import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../models/clinic_model.dart';
import '../models/doctor_model.dart';
import '../models/user_model.dart';
import '../services/firestore_service.dart';
import '../utils/constants.dart';
import '../utils/error_messages.dart';
import '../utils/specialty_labels.dart';
import '../widgets/clinic_brand.dart';
import '../widgets/doctor_card.dart';
import '../widgets/language_toggle.dart';
import '../widgets/state_widgets.dart';
import '../widgets/waiting_list.dart';
import 'doctor_details_screen.dart';
import 'doctors_list_screen.dart';
import 'medicine_lookup_screen.dart';

class HomeScreen extends StatelessWidget {
  final UserModel user;

  const HomeScreen({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    return ClinicEntryBuilder(
      builder: (context, clinic) => _HomeView(user: user, clinic: clinic),
    );
  }
}

class _HomeView extends StatefulWidget {
  final UserModel user;
  final ClinicModel? clinic;

  const _HomeView({required this.user, required this.clinic});

  @override
  State<_HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<_HomeView> {
  final _service = FirestoreService();

  // Built once: a clinic link shows that clinic's doctors, not the directory.
  late final Stream<List<DoctorModel>> _doctors = _service.doctorsStream(
    verifiedOnly: widget.user.isPatient,
    clinicId: widget.clinic?.id,
  );

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final user = widget.user;
    final clinic = widget.clinic;

    return Scaffold(
      appBar: AppBar(
        title:
            clinic == null ? Text(l.appTitle) : ClinicBrandTitle(clinic: clinic),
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
          if (user.isPatient) ...[
            const SizedBox(height: 20),
            WaitingListSummary(user: user),
          ],
          if (clinic != null) ...[
            const SizedBox(height: 20),
            ClinicHeaderCard(clinic: clinic),
          ],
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
          const SizedBox(height: 20),
          Text(
            l.medicineGuideTitle,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          const _MedicineSearchField(),
          const SizedBox(height: 4),
          Text(
            l.medicineSearchHelp,
            style: Theme.of(context).textTheme.bodySmall,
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
          if (clinic != null && clinic.services.isNotEmpty) ...[
            const SizedBox(height: 28),
            ClinicServicesCard(clinic: clinic),
          ],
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
            stream: _doctors,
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

/// The medicine search field on the home screen: type a name, press search,
/// and the lookup opens with that name already searched.
class _MedicineSearchField extends StatefulWidget {
  const _MedicineSearchField();

  @override
  State<_MedicineSearchField> createState() => _MedicineSearchFieldState();
}

class _MedicineSearchFieldState extends State<_MedicineSearchField> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _open(String rawQuery) {
    final query = rawQuery.trim();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MedicineLookupScreen(
          initialQuery: query.isEmpty ? null : query,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return TextField(
      controller: _controller,
      textInputAction: TextInputAction.search,
      onSubmitted: _open,
      decoration: InputDecoration(
        hintText: l.medicineSearchHint,
        prefixIcon: const Icon(Icons.medication_outlined),
        suffixIcon: IconButton(
          icon: const Icon(Icons.search),
          tooltip: l.medicineSearchAction,
          onPressed: () => _open(_controller.text),
        ),
      ),
    );
  }
}
