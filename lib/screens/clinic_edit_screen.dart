import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/gen/app_localizations.dart';
import '../models/clinic_model.dart';
import '../services/firestore_service.dart';
import '../utils/constants.dart';
import '../utils/entry_link.dart';
import '../utils/error_messages.dart';
import '../utils/logo_picker.dart';
import '../utils/specialty_labels.dart';
import '../widgets/custom_text_field.dart';

/// One row of the services editor.
class _ServiceDraft {
  final TextEditingController name = TextEditingController();
  final TextEditingController nameAr = TextEditingController();
  final TextEditingController price = TextEditingController();

  _ServiceDraft();

  _ServiceDraft.from(ClinicServiceItem item) {
    name.text = item.name;
    nameAr.text = item.nameAr;
    price.text = item.price > 0 ? item.price.toStringAsFixed(0) : '';
  }

  void dispose() {
    name.dispose();
    nameAr.dispose();
    price.dispose();
  }
}

/// Creates a clinic or edits an existing one.
///
/// Every field a clinic needs is on this screen, so adding a clinic never
/// needs a code change: name, specialty, address, phone, working hours, the
/// logo and the services with their prices.
class ClinicEditScreen extends StatefulWidget {
  final ClinicModel? clinic;

  const ClinicEditScreen({super.key, this.clinic});

  @override
  State<ClinicEditScreen> createState() => _ClinicEditScreenState();
}

class _ClinicEditScreenState extends State<ClinicEditScreen> {
  final _formKey = GlobalKey<FormState>();
  final _service = FirestoreService();

  late final TextEditingController _name;
  late final TextEditingController _nameAr;
  late final TextEditingController _address;
  late final TextEditingController _phone;
  late final TextEditingController _hours;
  late final TextEditingController _urgentSlots;

  late String _specialty;
  late bool _active;
  late String _logo;
  final List<_ServiceDraft> _services = [];
  bool _saving = false;

  bool get _isNew => widget.clinic == null;

  @override
  void initState() {
    super.initState();
    final clinic = widget.clinic;
    _name = TextEditingController(text: clinic?.name ?? '');
    _nameAr = TextEditingController(text: clinic?.nameAr ?? '');
    _address = TextEditingController(text: clinic?.address ?? '');
    _phone = TextEditingController(text: clinic?.phone ?? '');
    _hours = TextEditingController(text: clinic?.hours ?? '');
    _urgentSlots = TextEditingController(
      text: (clinic?.urgentSlotsPerDay ?? 2).toString(),
    );
    _specialty = clinic?.specialty ?? AppConstants.specialties.first;
    _active = clinic?.active ?? true;
    _logo = clinic?.logo ?? '';
    for (final item in clinic?.services ?? const <ClinicServiceItem>[]) {
      _services.add(_ServiceDraft.from(item));
    }
    if (_services.isEmpty) _services.add(_ServiceDraft());
  }

  @override
  void dispose() {
    _name.dispose();
    _nameAr.dispose();
    _address.dispose();
    _phone.dispose();
    _hours.dispose();
    _urgentSlots.dispose();
    for (final draft in _services) {
      draft.dispose();
    }
    super.dispose();
  }

  Future<void> _pickLogo() async {
    final l = AppLocalizations.of(context);
    try {
      final logo = await pickClinicLogo();
      if (logo == null || !mounted) return;
      setState(() => _logo = logo);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l.logoTryAnother)),
      );
    }
  }

  Future<void> _save() async {
    final l = AppLocalizations.of(context);
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final services = <ClinicServiceItem>[];
    for (final draft in _services) {
      final name = draft.name.text.trim();
      if (name.isEmpty) continue;
      final price = double.tryParse(
            draft.price.text.trim().replaceAll(',', ''),
          ) ??
          0;
      services.add(
        ClinicServiceItem(
          name: name,
          nameAr: draft.nameAr.text.trim(),
          price: price,
        ),
      );
    }

    final clinic = ClinicModel(
      id: widget.clinic?.id ?? '',
      name: _name.text.trim(),
      nameAr: _nameAr.text.trim(),
      specialty: _specialty,
      address: _address.text.trim(),
      phone: _phone.text.trim(),
      hours: _hours.text.trim(),
      logo: _logo,
      services: services,
      active: _active,
      urgentSlotsPerDay: int.tryParse(_urgentSlots.text.trim()) ?? 2,
    );

    setState(() => _saving = true);
    try {
      if (_isNew) {
        await _service.createClinic(clinic);
      } else {
        await _service.updateClinic(clinic);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l.clinicSaved)),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(friendlyError(e, l))),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _copyLink() async {
    final l = AppLocalizations.of(context);
    final clinic = widget.clinic;
    if (clinic == null) return;
    await Clipboard.setData(ClipboardData(text: EntryLink.linkFor(clinic.id)));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l.linkCopied)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final logo = ClinicModel(
      id: '',
      name: _name.text,
      logo: _logo,
    ).logoBytes;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isNew ? l.newClinic : l.editClinic),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Center(
              child: CircleAvatar(
                radius: 44,
                backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                backgroundImage: logo == null ? null : MemoryImage(logo),
                child: logo == null
                    ? const Icon(Icons.local_hospital_outlined, size: 40)
                    : null,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                OutlinedButton.icon(
                  onPressed: _saving ? null : _pickLogo,
                  icon: const Icon(Icons.upload_file),
                  label: Text(l.chooseLogo),
                ),
                if (_logo.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  TextButton(
                    onPressed: _saving
                        ? null
                        : () => setState(() => _logo = ''),
                    child: Text(l.removeLogo),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 20),
            CustomTextField(
              controller: _name,
              label: l.clinicNameLabel,
              icon: Icons.local_hospital_outlined,
              validator: (value) => (value == null || value.trim().isEmpty)
                  ? l.clinicNameRequired
                  : null,
            ),
            const SizedBox(height: 16),
            CustomTextField(
              controller: _nameAr,
              label: l.clinicNameArabic,
              icon: Icons.translate,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _specialty,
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
                if (value == null) return;
                setState(() => _specialty = value);
              },
            ),
            const SizedBox(height: 16),
            CustomTextField(
              controller: _address,
              label: l.address,
              icon: Icons.place_outlined,
            ),
            const SizedBox(height: 16),
            CustomTextField(
              controller: _phone,
              label: l.phoneNumber,
              icon: Icons.call_outlined,
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 16),
            CustomTextField(
              controller: _hours,
              label: l.workingHours,
              hint: l.workingHoursHint,
              icon: Icons.schedule,
            ),
            const SizedBox(height: 16),
            CustomTextField(
              controller: _urgentSlots,
              label: l.clinicUrgentSlots,
              hint: l.clinicUrgentSlotsHint,
              icon: Icons.priority_high,
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 12),
            SwitchListTile(
              value: _active,
              onChanged: (value) => setState(() => _active = value),
              title: Text(l.activeClinic),
              subtitle: Text(l.activeClinicHint),
            ),
            const Divider(height: 32),
            Text(
              l.services,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            ...List.generate(_services.length, (index) {
              final draft = _services[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              l.serviceNumber(index + 1),
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                          ),
                          IconButton(
                            tooltip: l.delete,
                            onPressed: _saving
                                ? null
                                : () => setState(() {
                                      _services.removeAt(index).dispose();
                                      if (_services.isEmpty) {
                                        _services.add(_ServiceDraft());
                                      }
                                    }),
                            icon: const Icon(Icons.delete_outline),
                          ),
                        ],
                      ),
                      CustomTextField(
                        controller: draft.name,
                        label: l.serviceName,
                        icon: Icons.medical_information_outlined,
                      ),
                      const SizedBox(height: 12),
                      CustomTextField(
                        controller: draft.nameAr,
                        label: l.serviceNameArabic,
                        icon: Icons.translate,
                      ),
                      const SizedBox(height: 12),
                      CustomTextField(
                        controller: draft.price,
                        label: l.priceEgp,
                        icon: Icons.payments_outlined,
                        keyboardType: TextInputType.number,
                        validator: (value) {
                          final text = value?.trim() ?? '';
                          if (text.isEmpty) return null;
                          if (double.tryParse(text.replaceAll(',', '')) ==
                              null) {
                            return l.invalidPrice;
                          }
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
              );
            }),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed:
                    _saving ? null : () => setState(() => _services.add(_ServiceDraft())),
                icon: const Icon(Icons.add),
                label: Text(l.addService),
              ),
            ),
            if (!_isNew) ...[
              const Divider(height: 32),
              Text(
                l.entryLinkLabel,
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: SelectableText(
                      EntryLink.linkFor(widget.clinic!.id),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                  IconButton(
                    tooltip: l.copyLink,
                    onPressed: _copyLink,
                    icon: const Icon(Icons.copy),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(l.saveClinic),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}
