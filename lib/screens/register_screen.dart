import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../services/auth_service.dart';
import '../utils/constants.dart';
import '../utils/error_messages.dart';
import '../utils/specialty_labels.dart';
import '../utils/validators.dart';
import '../widgets/custom_text_field.dart';
import '../widgets/language_toggle.dart';
import 'legal_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _authService = AuthService();

  String _role = AppConstants.rolePatient;
  String _specialty = AppConstants.specialties.first;
  bool _isLoading = false;
  bool _consentAccepted = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;
    final l = AppLocalizations.of(context);
    if (!_consentAccepted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l.consentRequired)),
      );
      return;
    }
    setState(() => _isLoading = true);
    try {
      await _authService.register(
        name: _nameController.text,
        email: _emailController.text,
        password: _passwordController.text,
        phone: _phoneController.text,
        role: _role,
        specialty: _specialty,
        consentAccepted: _consentAccepted,
      );
      if (!mounted) return;
      Navigator.popUntil(context, (route) => route.isFirst);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(friendlyError(e, l))),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(l.createAccountTitle),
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
                Text(
                  l.registerTitle,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 8),
                Text(l.registerSubtitle),
                const SizedBox(height: 20),
                SegmentedButton<String>(
                  segments: [
                    ButtonSegment(
                      value: AppConstants.rolePatient,
                      label: Text(l.patient),
                      icon: const Icon(Icons.person_outline),
                    ),
                    ButtonSegment(
                      value: AppConstants.roleDoctor,
                      label: Text(l.doctor),
                      icon: const Icon(Icons.medical_services_outlined),
                    ),
                  ],
                  selected: {_role},
                  onSelectionChanged: (selection) {
                    setState(() => _role = selection.first);
                  },
                ),
                const SizedBox(height: 20),
                CustomTextField(
                  controller: _nameController,
                  label: l.fullName,
                  icon: Icons.person_outline,
                  validator: (value) =>
                      Validators.requiredField(value, l.fullName, l),
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  controller: _emailController,
                  label: l.emailLabel,
                  icon: Icons.email_outlined,
                  keyboardType: TextInputType.emailAddress,
                  validator: (value) => Validators.email(value, l),
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  controller: _phoneController,
                  label: l.phoneNumber,
                  icon: Icons.phone_outlined,
                  keyboardType: TextInputType.phone,
                  validator: (value) => Validators.phone(value, l),
                ),
                if (_role == AppConstants.roleDoctor) ...[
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
                ],
                const SizedBox(height: 16),
                CustomTextField(
                  controller: _passwordController,
                  label: l.passwordLabel,
                  icon: Icons.lock_outline,
                  obscureText: true,
                  validator: (value) => Validators.password(value, l),
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  controller: _confirmPasswordController,
                  label: l.confirmPassword,
                  icon: Icons.lock_outline,
                  obscureText: true,
                  textInputAction: TextInputAction.done,
                  validator: (value) {
                    final required = Validators.requiredField(
                      value,
                      l.confirmPassword,
                      l,
                    );
                    if (required != null) return required;
                    if (value != _passwordController.text) {
                      return l.passwordsDontMatch;
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Checkbox(
                      value: _consentAccepted,
                      onChanged: (value) {
                        setState(() => _consentAccepted = value ?? false);
                      },
                    ),
                    Expanded(
                      child: InkWell(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const LegalScreen(),
                            ),
                          );
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: Text(
                            l.consentAgree,
                            style: const TextStyle(
                              decoration: TextDecoration.underline,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: _isLoading ? null : _register,
                  child: _isLoading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(l.registerButton),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
