import 'package:flutter/material.dart';

import '../models/doctor_model.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../utils/constants.dart';
import '../utils/validators.dart';
import '../widgets/custom_text_field.dart';
import '../widgets/state_widgets.dart';
import '../utils/error_messages.dart';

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

  final _firestoreService = FirestoreService();
  final _authService = AuthService();

  String _specialty = AppConstants.specialties.first;
  bool _isAvailable = true;
  bool _isSaving = false;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _nameController.text = widget.user.name;
    _phoneController.text = widget.user.phone;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _bioController.dispose();
    _clinicNameController.dispose();
    _clinicAddressController.dispose();
    _feeController.dispose();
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
      });
    });
  }

  Future<void> _save(DoctorModel? doctor) async {
    if (!_formKey.currentState!.validate()) return;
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
          isAvailable: _isAvailable,
        );
        await _firestoreService.updateDoctorProfile(updatedDoctor);
      } else {
        await _firestoreService.updateUserProfile(updatedUser);
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile saved.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(friendlyError(e))),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text('You will need to sign in again to use the app.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Stay signed in'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Log out'),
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
            body: ErrorView(message: 'Could not load doctor profile: ${friendlyError(snapshot.error!)}'),
          );
        }

        final doctor = snapshot.data;
        if (doctor != null) _initializeDoctorFields(doctor);
        return _buildScaffold(doctor);
      },
    );
  }

  Widget _buildScaffold(DoctorModel? doctor) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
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
                Chip(
                  label: Text(widget.user.isDoctor ? 'Doctor account' : 'Patient account'),
                ),
                const SizedBox(height: 28),
                CustomTextField(
                  controller: _nameController,
                  label: 'Full name',
                  icon: Icons.person_outline,
                  validator: (value) => Validators.requiredField(value, 'Name'),
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  controller: _phoneController,
                  label: 'Phone number',
                  icon: Icons.phone_outlined,
                  keyboardType: TextInputType.phone,
                  validator: Validators.phone,
                ),
                if (widget.user.isDoctor) ...[
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    value: _specialty,
                    decoration: const InputDecoration(
                      labelText: 'Specialty',
                      prefixIcon: Icon(Icons.medical_services_outlined),
                    ),
                    items: AppConstants.specialties
                        .map(
                          (specialty) => DropdownMenuItem(
                            value: specialty,
                            child: Text(specialty),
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
                    label: 'Professional biography',
                    icon: Icons.notes_outlined,
                    maxLines: 3,
                    validator: (value) =>
                        Validators.requiredField(value, 'Biography'),
                  ),
                  const SizedBox(height: 16),
                  CustomTextField(
                    controller: _clinicNameController,
                    label: 'Clinic name',
                    icon: Icons.local_hospital_outlined,
                    validator: (value) =>
                        Validators.requiredField(value, 'Clinic name'),
                  ),
                  const SizedBox(height: 16),
                  CustomTextField(
                    controller: _clinicAddressController,
                    label: 'Clinic address',
                    icon: Icons.location_on_outlined,
                    validator: (value) =>
                        Validators.requiredField(value, 'Clinic address'),
                  ),
                  const SizedBox(height: 16),
                  CustomTextField(
                    controller: _feeController,
                    label: 'Consultation fee (EGP)',
                    icon: Icons.payments_outlined,
                    keyboardType: TextInputType.number,
                    validator: (value) =>
                        Validators.positiveNumber(value, 'Consultation fee'),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Available for appointments'),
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
                      : const Text('Save profile'),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _confirmLogout,
                  icon: const Icon(Icons.logout),
                  label: const Text('Log out'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
