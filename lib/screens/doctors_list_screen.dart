import 'package:flutter/material.dart';

import '../models/doctor_model.dart';
import '../models/user_model.dart';
import '../services/firestore_service.dart';
import '../utils/constants.dart';
import '../widgets/doctor_card.dart';
import '../widgets/state_widgets.dart';
import 'doctor_details_screen.dart';
import '../utils/error_messages.dart';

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
    return Scaffold(
      appBar: AppBar(title: const Text('Doctors')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
            child: TextField(
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                hintText: 'Search by name, specialty, or clinic',
                prefixIcon: Icon(Icons.search),
              ),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Row(
              children: [
                FilterChip(
                  label: const Text('Available only'),
                  selected: _availableOnly,
                  onSelected: (value) => setState(() => _availableOnly = value),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('All specialties'),
                  selected: _specialty == null,
                  onSelected: (_) => setState(() => _specialty = null),
                ),
                const SizedBox(width: 8),
                ...AppConstants.specialties.map((specialty) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(specialty),
                      selected: _specialty == specialty,
                      onSelected: (_) => setState(() => _specialty = specialty),
                    ),
                  );
                }),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<List<DoctorModel>>(
              stream: _service.doctorsStream(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const LoadingView();
                }
                if (snapshot.hasError) {
                  return ErrorView(message: 'Could not load doctors: ${friendlyError(snapshot.error!)}');
                }

                final query = _searchController.text.trim().toLowerCase();
                final doctors = (snapshot.data ?? []).where((doctor) {
                  final matchesSpecialty =
                      _specialty == null || doctor.specialty == _specialty;
                  final matchesAvailability = !_availableOnly || doctor.isAvailable;
                  final searchable =
                      '${doctor.name} ${doctor.specialty} ${doctor.clinicName}'
                          .toLowerCase();
                  final matchesSearch = query.isEmpty || searchable.contains(query);
                  return matchesSpecialty && matchesAvailability && matchesSearch;
                }).toList();

                if (doctors.isEmpty) {
                  return const EmptyView(
                    message: 'No doctors match your search yet.',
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
