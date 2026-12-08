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

class DoctorsListScreen extends StatefulWidget {
  final UserModel user;
  final String? initialSpecialty;
  final String? initialSearch;

  const DoctorsListScreen({
    super.key,
    required this.user,
    this.initialSpecialty,
    this.initialSearch,
  });

  @override
  State<DoctorsListScreen> createState() => _DoctorsListScreenState();
}

class _DoctorsListScreenState extends State<DoctorsListScreen> {
  final _service = FirestoreService();
  final _searchController = TextEditingController();
  String? _specialty;
  bool _availableOnly = false;

  @override
  void initState() {
    super.initState();
    _specialty = widget.initialSpecialty;
    _searchController.text = widget.initialSearch ?? '';
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(l.doctorsTitle),
        actions: const [LanguageToggle()],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
            child: TextField(
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: l.searchByNameHint,
                prefixIcon: const Icon(Icons.search),
              ),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Row(
              children: [
                FilterChip(
                  label: Text(l.availableOnly),
                  selected: _availableOnly,
                  onSelected: (value) => setState(() => _availableOnly = value),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: Text(l.allSpecialties),
                  selected: _specialty == null,
                  onSelected: (_) => setState(() => _specialty = null),
                ),
                const SizedBox(width: 8),
                ...AppConstants.specialties.map((specialty) {
                  return Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: ChoiceChip(
                      label: Text(specialtyLabel(specialty, l)),
                      selected: _specialty == specialty,
                      onSelected: (_) => setState(() => _specialty = specialty),
                    ),
                  );
                }),
              ],
            ),
          ),
          if (widget.user.isPatient)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
              child: Row(
                children: [
                  const Icon(Icons.verified, size: 16, color: Colors.blue),
                  const SizedBox(width: 6),
                  Expanded(child: Text(l.verifiedOnlyNote)),
                ],
              ),
            ),
          Expanded(
            child: StreamBuilder<List<DoctorModel>>(
              stream: _service.doctorsStream(
                verifiedOnly: widget.user.isPatient,
              ),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const LoadingView();
                }
                if (snapshot.hasError) {
                  return ErrorView(
                    message: l.couldNotLoadDoctors(
                      friendlyError(snapshot.error!, l),
                    ),
                  );
                }

                final query = _searchController.text.trim().toLowerCase();
                final doctors = (snapshot.data ?? []).where((doctor) {
                  final matchesSpecialty =
                      _specialty == null || doctor.specialty == _specialty;
                  final matchesAvailability =
                      !_availableOnly || doctor.isAvailable;
                  final searchable =
                      '${doctor.name} ${doctor.specialty} ${doctor.clinicName}'
                          .toLowerCase();
                  final matchesSearch =
                      query.isEmpty || searchable.contains(query);
                  return matchesSpecialty &&
                      matchesAvailability &&
                      matchesSearch;
                }).toList();

                if (doctors.isEmpty) {
                  return EmptyView(
                    message: l.noDoctorsMatch,
                    icon: Icons.search_off,
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.all(20),
                  itemCount: doctors.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final doctor = doctors[index];
                    return DoctorCard(
                      doctor: doctor,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => DoctorDetailsScreen(
                              user: widget.user,
                              doctor: doctor,
                            ),
                          ),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
