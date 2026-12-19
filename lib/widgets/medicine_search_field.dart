import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../screens/medicine_lookup_screen.dart';

/// The medicine search field.
///
/// Type a name, press search, and the lookup screen opens with that name
/// already searched, so the result is one step away. Used on the home screen.
class MedicineSearchField extends StatefulWidget {
  const MedicineSearchField({super.key});

  @override
  State<MedicineSearchField> createState() => _MedicineSearchFieldState();
}

class _MedicineSearchFieldState extends State<MedicineSearchField> {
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
