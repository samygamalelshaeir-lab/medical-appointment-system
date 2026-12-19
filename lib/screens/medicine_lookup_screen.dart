import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../models/medicine_label.dart';
import '../services/medicine_lookup_service.dart';
import '../utils/favourites_store.dart';
import '../utils/medicine_text.dart';
import '../widgets/language_toggle.dart';
import '../widgets/state_widgets.dart';
import 'medicine_details_screen.dart';

/// Search for a medicine by name and show what its label says about it.
///
/// The screen only ever shows what openFDA returns for the name that was typed.
/// When nothing matches, it says so instead of offering something close.
class MedicineLookupScreen extends StatefulWidget {
  /// Optional name to search as soon as the screen opens.
  final String? initialQuery;

  const MedicineLookupScreen({super.key, this.initialQuery});

  @override
  State<MedicineLookupScreen> createState() => _MedicineLookupScreenState();
}

class _MedicineLookupScreenState extends State<MedicineLookupScreen> {
  static const List<String> _examples = ['metformin', 'paracetamol', 'augmentin'];

  final _service = MedicineLookupService();
  final _controller = TextEditingController();

  bool _isSearching = false;
  MedicineSearchOutcome? _outcome;
  List<SavedMedicine> _saved = const [];

  @override
  void initState() {
    super.initState();
    final initial = widget.initialQuery?.trim() ?? '';
    if (initial.isNotEmpty) {
      _controller.text = initial;
      WidgetsBinding.instance.addPostFrameCallback((_) => _search(initial));
    }
    _loadSaved();
  }

  Future<void> _loadSaved() async {
    final saved = await FavouritesStore.load();
    if (!mounted) return;
    setState(() => _saved = saved);
  }

  Future<void> _openSaved(SavedMedicine item) async {
    setState(() => _isSearching = true);
    final label = await _service.labelForSetId(item.setId);
    if (!mounted) return;
    setState(() => _isSearching = false);
    if (label == null) {
      _controller.text = item.name;
      await _search(item.name);
      return;
    }
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => MedicineDetailsScreen(label: label)),
    );
    _loadSaved();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _search(String rawQuery) async {
    final query = rawQuery.trim();
    if (query.isEmpty) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _isSearching = true;
      _outcome = null;
    });

    final outcome = await _service.search(query);
    if (!mounted) return;
    setState(() {
      _isSearching = false;
      _outcome = outcome;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(l.medicineGuideTitle),
        actions: const [LanguageToggle()],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
            child: TextField(
              controller: _controller,
              textInputAction: TextInputAction.search,
              onSubmitted: _search,
              decoration: InputDecoration(
                hintText: l.medicineSearchHint,
                prefixIcon: const Icon(Icons.medication_outlined),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.search),
                  tooltip: l.medicineSearchAction,
                  onPressed: () => _search(_controller.text),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Text(
              l.medicineSearchHelp,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Row(
              children: [
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: Text(
                    l.medicineExamples,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
                ..._examples.map((example) {
                  return Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: ActionChip(
                      label: Text(example),
                      onPressed: () {
                        _controller.text = example;
                        _search(example);
                      },
                    ),
                  );
                }),
              ],
            ),
          ),
          Expanded(child: _buildBody(l)),
        ],
      ),
    );
  }

  Widget _buildBody(AppLocalizations l) {
    if (_isSearching) return const LoadingView();

    final outcome = _outcome;
    if (outcome == null) {
      if (_saved.isEmpty) {
        return EmptyView(
          message: l.medicineSearchPrompt,
          icon: Icons.medication_outlined,
        );
      }
      return ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Row(
            children: [
              Icon(Icons.bookmark, size: 18, color: Theme.of(context).colorScheme.primary),
              const SizedBox(width: 8),
              Text(l.medicineSavedTitle, style: Theme.of(context).textTheme.titleMedium),
            ],
          ),
          const SizedBox(height: 8),
          ..._saved.map((item) {
            return ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.medication_outlined),
              title: Text(item.name),
              subtitle: item.genericName.isEmpty ? null : Text(item.genericName),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _openSaved(item),
            );
          }),
        ],
      );
    }

    if (outcome.hasError) {
      return _Message(
        icon: Icons.cloud_off,
        title: l.medicineLoadFailedTitle,
        body: l.medicineLoadFailed,
        action: TextButton.icon(
          onPressed: () => _search(_controller.text),
          icon: const Icon(Icons.refresh),
          label: Text(l.medicineRetry),
        ),
      );
    }

    if (!outcome.isFound) {
      return _Message(
        icon: Icons.search_off,
        title: l.medicineNotFoundTitle,
        body: l.medicineNotFoundBody,
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(20),
      itemCount: outcome.matches.length + 1,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        if (index == 0) {
          final searchedAs = outcome.searchedAs;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (searchedAs != null) ...[
                Text(
                  l.medicineAliasUsed(_controller.text.trim(), searchedAs),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 6),
              ],
              Row(
                children: [
                  Icon(
                    Icons.verified_outlined,
                    size: 16,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      l.medicineSourceLabel,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ],
          );
        }

        final label = outcome.matches[index - 1];
        return _MedicineCard(
          label: label,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => MedicineDetailsScreen(label: label),
              ),
            ).then((_) => _loadSaved());
          },
        );
      },
    );
  }
}

class _MedicineCard extends StatelessWidget {
  final MedicineLabel label;
  final VoidCallback onTap;

  const _MedicineCard({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label.name, style: theme.textTheme.titleMedium),
              if (label.genericName.isNotEmpty &&
                  label.genericName.toLowerCase() != label.name.toLowerCase()) ...[
                const SizedBox(height: 4),
                Text(
                  l.medicineGenericName(ltrIsolate(label.genericName)),
                  style: theme.textTheme.bodySmall,
                ),
              ],
              if (label.manufacturer.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  l.medicineManufacturer(ltrIsolate(label.manufacturer)),
                  style: theme.textTheme.bodySmall,
                ),
              ],
              if (label.dosageForm.isNotEmpty || label.route.isNotEmpty) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (label.dosageForm.isNotEmpty)
                      Chip(
                        label: Text(label.dosageForm),
                        visualDensity: VisualDensity.compact,
                      ),
                    if (label.route.isNotEmpty)
                      Chip(
                        label: Text(label.route),
                        visualDensity: VisualDensity.compact,
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// A centred icon, a title, an explanation and an optional action.
class _Message extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;
  final Widget? action;

  const _Message({
    required this.icon,
    required this.title,
    required this.body,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: theme.colorScheme.outline),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(body, textAlign: TextAlign.center),
            if (action != null) ...[
              const SizedBox(height: 12),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}
