import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../models/doctor_model.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../utils/app_locale.dart';
import '../utils/constants.dart';
import '../utils/error_messages.dart';
import '../utils/specialty_labels.dart';
import '../utils/validators.dart';
import '../widgets/custom_text_field.dart';
import '../widgets/language_toggle.dart';
import '../widgets/state_widgets.dart';
import 'admin_clinics_screen.dart';
import 'admin_verify_screen.dart';
import 'legal_screen.dart';
import 'medicine_lookup_screen.dart';

class ProfileScreen extends StatefulWidget {
  final UserModel user;

  const ProfileScreen({super.key, required this.user});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _bioController = TextEditingController();
  final _clinicNameController = TextEditingController();
  final _clinicAddressController = TextEditingController();
  final _feeController = TextEditingController();
  final _urgentFeeController = TextEditingController();

  final _firestoreService = FirestoreService();
  final _authService = AuthService();

  String _specialty = AppConstants.specialties.first;
  bool _isAvailable = true;
  bool _isSaving = false;
  bool _initialized = false;

  bool _isOwner = false;

  @override
  void initState() {
    super.initState();
    _nameController.text = widget.user.name;
    _phoneController.text = widget.user.phone;
    _loadOwner();
  }

  /// Admin screens are shown only to accounts listed in the admins
  /// collection, so the owner's address never has to live in the code.
  Future<void> _loadOwner() async {
    final uid = _authService.currentUser?.uid;
    if (uid == null) return;
    final isOwner = await _firestoreService.isAdmin(uid);
    if (!mounted) return;
    setState(() => _isOwner = isOwner);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _bioController.dispose();
    _clinicNameController.dispose();
    _clinicAddressController.dispose();
    _feeController.dispose();
    _urgentFeeController.dispose();
    super.dispose();
  }

  void _initializeDoctorFields(DoctorModel doctor) {
    if (_initialized) return;
    _initialized = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() {
        _specialty = AppConstants.specialties.contains(doctor.specialty)
            ? doctor.specialty
            : AppConstants.specialties.first;
        _isAvailable = doctor.isAvailable;
        _bioController.text = doctor.bio;
        _clinicNameController.text = doctor.clinicName;
        _clinicAddressController.text = doctor.clinicAddress;
        _feeController.text = doctor.consultationFee.toStringAsFixed(0);
        _urgentFeeController.text = doctor.urgentConsultationFee > 0
            ? doctor.urgentConsultationFee.toStringAsFixed(0)
            : '';
      });
    });
  }

  Future<void> _save(DoctorModel? doctor) async {
    if (!_formKey.currentState!.validate()) return;
    final l = AppLocalizations.of(context);
    setState(() => _isSaving = true);

    try {
      final updatedUser = widget.user.copyWith(
        name: _nameController.text.trim(),
        phone: _phoneController.text.trim(),
      );

      if (widget.user.isDoctor) {
        final updatedDoctor = (doctor ??
                DoctorModel(
                  uid: widget.user.uid,
                  name: updatedUser.name,
                  email: updatedUser.email,
                  phone: updatedUser.phone,
                  specialty: _specialty,
                ))
            .copyWith(
          name: updatedUser.name,
          phone: updatedUser.phone,
          specialty: _specialty,
          bio: _bioController.text.trim(),
          clinicName: _clinicNameController.text.trim(),
          clinicAddress: _clinicAddressController.text.trim(),
          consultationFee: double.parse(_feeController.text.trim()),
          urgentConsultationFee:
              double.tryParse(_urgentFeeController.text.trim()) ?? 0,
          isAvailable: _isAvailable,
        );
        await _firestoreService.updateDoctorProfile(updatedDoctor);
      } else {
        await _firestoreService.updateUserProfile(updatedUser);
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l.profileSaved)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(friendlyError(e, l))),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _confirmLogout() async {
    final l = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.logOutQ),
        content: Text(l.logOutBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l.staySignedIn),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l.logOut),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await _authService.signOut();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);

    if (!widget.user.isDoctor) {
      return _buildScaffold(null);
    }

    return StreamBuilder<DoctorModel?>(
      stream: _firestoreService.doctorStream(widget.user.uid),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: LoadingView());
        }
        if (snapshot.hasError) {
          return Scaffold(
            body: ErrorView(
              message: l.couldNotLoadDoctorProfile(
                friendlyError(snapshot.error!, l),
              ),
            ),
          );
        }

        final doctor = snapshot.data;
        if (doctor != null) _initializeDoctorFields(doctor);
        return _buildScaffold(doctor);
      },
    );
  }

  Widget _buildScaffold(DoctorModel? doctor) {
    final l = AppLocalizations.of(context);
    final languageCode = AppLocale.languageCodeOf(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(l.profileTitle),
        actions: const [LanguageToggle()],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const CircleAvatar(
                  radius: 42,
                  child: Icon(Icons.person, size: 42),
                ),
                const SizedBox(height: 16),
                Text(
                  widget.user.name,
                  style: Theme.of(context).textTheme.headlineSmall,
                  textAlign: TextAlign.center,
                ),
                Text(widget.user.email, textAlign: TextAlign.center),
                const SizedBox(height: 8),
                Center(
                  child: Chip(
                    label: Text(
                      widget.user.isDoctor ? l.doctorAccount : l.patientAccount,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.translate),
                            const SizedBox(width: 10),
                            Text(
                              l.languageSetting,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        SegmentedButton<String>(
                          segments: [
                            ButtonSegment(
                              value: 'en',
                              label: Text(l.english),
                            ),
                            ButtonSegment(
                              value: 'ar',
                              label: Text(l.arabic),
                            ),
                          ],
                          selected: {languageCode},
                          onSelectionChanged: (selection) =>
                              AppLocale.setLanguage(context, selection.first),
                        ),
                      ],
                    ),
                  ),
                ),
                Card(
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.medication_outlined),
                        title: Text(l.medicineGuideTitle),
                        subtitle: Text(l.medicineGuideSubtitle),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const MedicineLookupScreen(),
                            ),
                          );
                        },
                      ),
                      ListTile(
                        leading: const Icon(Icons.privacy_tip_outlined),
                        title: Text(l.privacyPolicyTitle),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const LegalScreen(),
                            ),
                          );
                        },
                      ),
                      ListTile(
                        leading: const Icon(Icons.description_outlined),
                        title: Text(l.termsTitle),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  const LegalScreen(showTermsFirst: true),
                            ),
                          );
                        },
                      ),
                      if (_isOwner)
                        ListTile(
                          leading: const Icon(Icons.local_hospital_outlined),
                          title: Text(l.clinicsTitle),
                          subtitle: Text(l.clinicsSubtitle),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const AdminClinicsScreen(),
                              ),
                            );
                          },
                        ),
                      if (_isOwner)
                        ListTile(
                          leading: const Icon(Icons.verified_user_outlined),
                          title: Text(l.verifyDoctorsTitle),
                          subtitle: Text(l.verifyDoctorsSubtitle),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const AdminVerifyScreen(),
                              ),
                            );
                          },
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                CustomTextField(
                  controller: _nameController,
                  label: l.fullName,
                  icon: Icons.person_outline,
                  validator: (value) =>
                      Validators.requiredField(value, l.fullName, l),
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  controller: _phoneController,
                  label: l.phoneNumber,
                  icon: Icons.phone_outlined,
                  keyboardType: TextInputType.phone,
                  validator: (value) => Validators.phone(value, l),
                ),
                if (widget.user.isDoctor) ...[
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    value: _specialty,
                    decoration: InputDecoration(
                      labelText: l.specialty,
                      prefixIcon: const Icon(Icons.medical_services_outlined),
                    ),
                    items: AppConstants.specialties
                        .map(
                          (specialty) => DropdownMenuItem(
                            value: specialty,
                            child: Text(specialtyLabel(specialty, l)),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) setState(() => _specialty = value);
                    },
                  ),
                  const SizedBox(height: 16),
                  CustomTextField(
                    controller: _bioController,
                    label: l.professionalBiography,
                    icon: Icons.notes_outlined,
                    maxLines: 3,
                    validator: (value) => Validators.requiredField(
                      value,
                      l.professionalBiography,
                      l,
                    ),
                  ),
                  const SizedBox(height: 16),
                  CustomTextField(
                    controller: _clinicNameController,
                    label: l.clinicName,
                    icon: Icons.local_hospital_outlined,
                    validator: (value) =>
                        Validators.requiredField(value, l.clinicName, l),
                  ),
                  const SizedBox(height: 16),
                  CustomTextField(
                    controller: _clinicAddressController,
                    label: l.clinicAddress,
                    icon: Icons.location_on_outlined,
                    validator: (value) =>
                        Validators.requiredField(value, l.clinicAddress, l),
                  ),
                  const SizedBox(height: 16),
                  CustomTextField(
                    controller: _feeController,
                    label: l.consultationFeeEgp,
                    icon: Icons.payments_outlined,
                    keyboardType: TextInputType.number,
                    validator: (value) => Validators.positiveNumber(
                      value,
                      l.consultationFee,
                      l,
                    ),
                  ),
                  const SizedBox(height: 16),
                  CustomTextField(
                    controller: _urgentFeeController,
                    label: l.urgentConsultationFee,
                    icon: Icons.bolt_outlined,
                    keyboardType: TextInputType.number,
                    hint: l.urgentFeeHint,
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l.availableForAppointments),
                    value: _isAvailable,
                    onChanged: (value) => setState(() => _isAvailable = value),
                  ),
                ],
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: _isSaving ? null : () => _save(doctor),
                  child: _isSaving
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(l.saveProfile),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _confirmLogout,
                  icon: const Icon(Icons.logout),
                  label: Text(l.logOut),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
