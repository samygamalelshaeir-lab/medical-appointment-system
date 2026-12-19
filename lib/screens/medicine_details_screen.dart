import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/gen/app_localizations.dart';
import '../models/medicine_label.dart';
import '../services/medicine_lookup_service.dart';
import '../services/translation_service.dart';
import '../utils/favourites_store.dart';
import '../utils/medicine_text.dart';
import '../widgets/language_toggle.dart';

/// Everything the label says about one medicine, in the label's own words.
///
/// The text is shown under the label's field names so a reader can tell which
/// part of the approved labelling each paragraph came from. Side effects and
/// warnings are shown in full, never shortened.
class MedicineDetailsScreen extends StatefulWidget {
  final MedicineLabel label;

  const MedicineDetailsScreen({super.key, required this.label});

  @override
  State<MedicineDetailsScreen> createState() => _MedicineDetailsScreenState();
}

class _MedicineDetailsScreenState extends State<MedicineDetailsScreen> {
  final _service = MedicineLookupService();
  final _translation = TranslationService();

  final _arabicBySection = <MedicineSectionKind, String>{};
  final _translating = <MedicineSectionKind>{};
  final _translationFailed = <MedicineSectionKind>{};

  bool _isSaved = false;
  List<MedicineLabel> _alternatives = const [];

  String? _arabicName;
  bool _isLoadingArabicName = false;

  @override
  void initState() {
    super.initState();
    if (widget.label.uniiCodes.isNotEmpty) {
      _isLoadingArabicName = true;
      _loadArabicName();
    }
    _loadSaved();
    _loadAlternatives();
  }

  Future<void> _loadSaved() async {
    final saved = await FavouritesStore.load();
    if (!mounted) return;
    setState(() {
      _isSaved = saved.any((item) => item.setId == widget.label.setId);
    });
  }

  Future<void> _toggleSaved() async {
    final updated = await FavouritesStore.toggle(SavedMedicine(
      setId: widget.label.setId,
      name: widget.label.name,
      genericName: widget.label.genericName,
    ));
    if (!mounted) return;
    final saved = updated.any((item) => item.setId == widget.label.setId);
    final l = AppLocalizations.of(context);
    setState(() => _isSaved = saved);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(saved ? l.medicineSaveToast : l.medicineRemoveToast),
      ),
    );
  }

  Future<void> _loadAlternatives() async {
    final others = await _service.alternativesFor(widget.label);
    if (!mounted) return;
    setState(() => _alternatives = others);
  }

  /// Copies a short summary of this label, so it can be sent to someone.
  Future<void> _share() async {
    final l = AppLocalizations.of(context);
    final label = widget.label;
    final lines = <String>[
      label.name,
      if (label.genericName.isNotEmpty) label.genericName,
      l.medicineSourceLabel,
      if (label.dailyMedUrl.isNotEmpty) label.dailyMedUrl,
      l.medicineDisclaimer,
    ];
    await Clipboard.setData(ClipboardData(text: lines.join('\n')));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l.medicineShareCopied)),
    );
  }

  Future<void> _loadArabicName() async {
    final name = await _service.arabicNameFor(widget.label.uniiCodes);
    if (!mounted) return;
    setState(() {
      _arabicName = name;
      _isLoadingArabicName = false;
    });
  }

  /// Machine translation of one section, shown under the English text.
  Future<void> _translateSection(MedicineSection section) async {
    setState(() {
      _translating.add(section.kind);
      _translationFailed.remove(section.kind);
    });
    final arabic = await _translation.toArabic(section.body);
    if (!mounted) return;
    setState(() {
      _translating.remove(section.kind);
      if (arabic == null) {
        _translationFailed.add(section.kind);
      } else {
        _arabicBySection[section.kind] = arabic;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final label = widget.label;
    final sections = buildMedicineSections(label.sections);
    final hasBenefits = sections.any((s) => s.kind == MedicineSectionKind.benefits);

    return Scaffold(
      appBar: AppBar(
        title: Text(l.medicineDetailsTitle),
        actions: [
          IconButton(
            tooltip: l.medicineSave,
            icon: Icon(_isSaved ? Icons.bookmark : Icons.bookmark_border),
            onPressed: _toggleSaved,
          ),
          IconButton(
            tooltip: l.medicineShare,
            icon: const Icon(Icons.ios_share),
            onPressed: _share,
          ),
          const LanguageToggle(),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _HeaderCard(label: label),
          const SizedBox(height: 12),
          if (_alternatives.isNotEmpty) ...[
            _AlternativesCard(
              alternatives: _alternatives,
              onOpen: (other) {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => MedicineDetailsScreen(label: other),
                  ),
                );
              },
            ),
            const SizedBox(height: 12),
          ],
          _ArabicNameCard(
            isLoading: _isLoadingArabicName,
            arabicName: _arabicName,
          ),
          const SizedBox(height: 12),
          _SourceCard(label: label),
          const SizedBox(height: 12),
          _DisclaimerCard(),
          const SizedBox(height: 20),
          ...sections.map((section) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _SectionCard(
                  section: section,
                  arabic: _arabicBySection[section.kind],
                  isTranslating: _translating.contains(section.kind),
                  translationFailed: _translationFailed.contains(section.kind),
                  onTranslate: section.kind == MedicineSectionKind.dosage ||
                          section.kind == MedicineSectionKind.warnings
                      ? null
                      : () => _translateSection(section),
                ),
              )),
          if (!hasBenefits)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _SectionCard(
                section: MedicineSection(
                  kind: MedicineSectionKind.benefits,
                  sourceField: '',
                  body: l.medicineNoBenefitsSection,
                ),
                isNote: true,
              ),
            ),
          const SizedBox(height: 8),
          Text(
            l.medicineSourceFooter,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _HeaderCard extends StatelessWidget {
  final MedicineLabel label;

  const _HeaderCard({required this.label});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final chips = <String>[
      if (label.dosageForm.isNotEmpty) label.dosageForm,
      if (label.route.isNotEmpty) label.route,
      if (label.productType.isNotEmpty) label.productType,
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label.name, style: theme.textTheme.headlineSmall),
            if (label.genericName.isNotEmpty &&
                label.genericName.toLowerCase() != label.name.toLowerCase()) ...[
              const SizedBox(height: 4),
              Text(
                l.medicineGenericName(ltrIsolate(label.genericName)),
                style: theme.textTheme.bodyMedium,
              ),
            ],
            if (label.manufacturer.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                l.medicineManufacturer(ltrIsolate(label.manufacturer)),
                style: theme.textTheme.bodySmall,
              ),
            ],
            if (label.effectiveTime.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                l.medicineLabelDate(ltrIsolate(formatLabelDate(label.effectiveTime))),
                style: theme.textTheme.bodySmall,
              ),
            ],
            if (chips.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: chips
                    .map((text) => Chip(
                          label: Text(text),
                          visualDensity: VisualDensity.compact,
                        ))
                    .toList(),
              ),
            ],
            if (label.pharmClasses.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                l.medicinePharmClass(ltrIsolate(label.pharmClasses.take(2).join(' · '))),
                style: theme.textTheme.bodySmall,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ArabicNameCard extends StatelessWidget {
  final bool isLoading;
  final String? arabicName;

  const _ArabicNameCard({required this.isLoading, required this.arabicName});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);

    if (isLoading) {
      return Row(
        children: [
          const SizedBox(
            width: 14,
            height: 14,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              l.medicineArabicNameLoading,
              style: theme.textTheme.bodySmall,
            ),
          ),
        ],
      );
    }

    if (arabicName != null) {
      return Card(
        color: theme.colorScheme.primaryContainer,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l.medicineArabicName(arabicName!),
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 4),
              Text(
                l.medicineArabicNameSource,
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
        ),
      );
    }

    return Text(
      l.medicineArabicNameMissing,
      style: theme.textTheme.bodySmall,
    );
  }
}

class _SourceCard extends StatelessWidget {
  final MedicineLabel label;

  const _SourceCard({required this.label});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final url = label.dailyMedUrl;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.verified_outlined, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l.medicineSourceLabel,
                    style: theme.textTheme.titleSmall,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(l.medicineSourceNote, style: theme.textTheme.bodySmall),
            if (url.isNotEmpty) ...[
              const SizedBox(height: 8),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  onPressed: () => launchUrl(
                    Uri.parse(url),
                    mode: LaunchMode.externalApplication,
                  ),
                  icon: const Icon(Icons.open_in_new, size: 18),
                  label: Text(l.medicineOpenLabel),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DisclaimerCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Card(
      color: theme.colorScheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.info_outline, color: theme.colorScheme.onErrorContainer),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                l.medicineDisclaimer,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onErrorContainer,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final MedicineSection section;
  final bool isNote;
  final String? arabic;
  final bool isTranslating;
  final bool translationFailed;

  /// Null when the section is shown in English only: dosage and warnings are
  /// not machine translated, so nobody reads a translation as the label's own
  /// instructions.
  final VoidCallback? onTranslate;

  const _SectionCard({
    required this.section,
    this.isNote = false,
    this.arabic,
    this.isTranslating = false,
    this.translationFailed = false,
    this.onTranslate,
  });

  static IconData _iconFor(MedicineSectionKind kind) {
    switch (kind) {
      case MedicineSectionKind.whatFor:
        return Icons.medical_information_outlined;
      case MedicineSectionKind.howItWorks:
        return Icons.science_outlined;
      case MedicineSectionKind.benefits:
        return Icons.thumb_up_alt_outlined;
      case MedicineSectionKind.sideEffects:
        return Icons.warning_amber_outlined;
      case MedicineSectionKind.warnings:
        return Icons.report_problem_outlined;
      case MedicineSectionKind.contraindications:
        return Icons.block;
      case MedicineSectionKind.dosage:
        return Icons.medication_liquid_outlined;
      case MedicineSectionKind.interactions:
        return Icons.sync_alt;
      case MedicineSectionKind.pregnancy:
        return Icons.pregnant_woman_outlined;
      case MedicineSectionKind.clinicalPharmacology:
        return Icons.biotech_outlined;
    }
  }

  static String _titleFor(MedicineSectionKind kind, AppLocalizations l) {
    switch (kind) {
      case MedicineSectionKind.whatFor:
        return l.medicineWhatFor;
      case MedicineSectionKind.howItWorks:
        return l.medicineHowItWorks;
      case MedicineSectionKind.benefits:
        return l.medicineBenefits;
      case MedicineSectionKind.sideEffects:
        return l.medicineSideEffects;
      case MedicineSectionKind.warnings:
        return l.medicineWarnings;
      case MedicineSectionKind.contraindications:
        return l.medicineContraindications;
      case MedicineSectionKind.dosage:
        return l.medicineDosage;
      case MedicineSectionKind.interactions:
        return l.medicineInteractions;
      case MedicineSectionKind.pregnancy:
        return l.medicinePregnancy;
      case MedicineSectionKind.clinicalPharmacology:
        return l.medicineClinicalPharmacology;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final isWarning = section.kind == MedicineSectionKind.sideEffects ||
        section.kind == MedicineSectionKind.warnings;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  _iconFor(section.kind),
                  size: 20,
                  color: isWarning
                      ? theme.colorScheme.error
                      : theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _titleFor(section.kind, l),
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: isWarning ? theme.colorScheme.error : null,
                    ),
                  ),
                ),
              ],
            ),
            if (section.sourceField.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                section.sourceField,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.outline,
                ),
              ),
            ],
            const SizedBox(height: 10),
            Directionality(
              textDirection: medicineTextDirection(
                section.body,
                Directionality.of(context),
              ),
              child: SelectableText(
                section.body,
                textAlign: TextAlign.start,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontStyle: isNote ? FontStyle.italic : null,
                  height: 1.5,
                ),
              ),
            ),
            if (isTranslating) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      l.medicineTranslating,
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ],
            if (translationFailed) ...[
              const SizedBox(height: 10),
              Text(
                l.medicineTranslationFailed,
                style: theme.textTheme.bodySmall,
              ),
            ],
            if (arabic != null) ...[
              const SizedBox(height: 14),
              const Divider(),
              const SizedBox(height: 6),
              Text(
                l.medicineTranslationLabel,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.outline,
                ),
              ),
              const SizedBox(height: 6),
              Directionality(
                textDirection: TextDirection.rtl,
                child: SelectableText(
                  arabic!,
                  textAlign: TextAlign.start,
                  style: theme.textTheme.bodyMedium?.copyWith(height: 1.6),
                ),
              ),
            ],
            if (onTranslate != null && arabic == null && !isTranslating) ...[
              const SizedBox(height: 6),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  onPressed: onTranslate,
                  icon: const Icon(Icons.translate, size: 18),
                  label: Text(l.medicineTranslate),
                ),
              ),
            ],
            if (onTranslate == null) ...[
              const SizedBox(height: 10),
              Text(
                l.medicineTranslationEnglishOnly,
                style: theme.textTheme.bodySmall,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Other brands that carry the same active ingredient, with the caveat that
/// makes them a lead rather than a swap.
class _AlternativesCard extends StatelessWidget {
  final List<MedicineLabel> alternatives;
  final void Function(MedicineLabel) onOpen;

  const _AlternativesCard({required this.alternatives, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.swap_horiz, size: 20, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l.medicineAlternativesTitle,
                    style: theme.textTheme.titleSmall,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ...alternatives.map((other) {
              return InkWell(
                onTap: () => onOpen(other),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      const Icon(Icons.chevron_right, size: 18),
                      const SizedBox(width: 6),
                      Expanded(child: Text(other.name)),
                      if (other.dosageForm.isNotEmpty)
                        Text(
                          other.dosageForm,
                          style: theme.textTheme.bodySmall,
                        ),
                    ],
                  ),
                ),
              );
            }),
            const SizedBox(height: 8),
            Text(l.medicineAlternativesNote, style: theme.textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}
