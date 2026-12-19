/// Names people type that the label database does not index, mapped to the
/// name it does.
///
/// Every pair here was checked against RxNorm (rxnav.nlm.nih.gov, the US
/// National Library of Medicine's drug vocabulary) on 19 December 2026:
///
/// * The four international names resolve to the same RxCUI as the US name
///   (paracetamol 161, salbutamol 435, frusemide 4603, lignocaine 6387).
/// * The seven brands appear in RxNorm's own product names, e.g.
///   "diclofenac potassium 50 MG Oral Tablet [Cataflam]".
///
/// A pair is only added when a source confirms it. Nothing is guessed from
/// memory, and a name that is not here keeps the honest "not found" answer.
library;

class MedicineAlias {
  /// The name a person types.
  final String typed;

  /// The name the label database indexes.
  final String searched;

  const MedicineAlias({required this.typed, required this.searched});
}

const List<MedicineAlias> medicineAliases = [
  // International nonproprietary names that differ from the US name.
  MedicineAlias(typed: 'paracetamol', searched: 'acetaminophen'),
  MedicineAlias(typed: 'salbutamol', searched: 'albuterol'),
  MedicineAlias(typed: 'frusemide', searched: 'furosemide'),
  MedicineAlias(typed: 'lignocaine', searched: 'lidocaine'),
  // Brand names sold in Egypt, mapped to their active ingredient.
  MedicineAlias(typed: 'panadol', searched: 'acetaminophen'),
  MedicineAlias(typed: 'cataflam', searched: 'diclofenac'),
  MedicineAlias(typed: 'voltaren', searched: 'diclofenac'),
  MedicineAlias(typed: 'flagyl', searched: 'metronidazole'),
  MedicineAlias(typed: 'ventolin', searched: 'albuterol'),
  MedicineAlias(typed: 'zithromax', searched: 'azithromycin'),
  MedicineAlias(typed: 'augmentin', searched: 'amoxicillin'),
];

/// The name to search instead, or null when the typed name is used as it is.
String? medicineAliasTarget(String rawQuery) {
  final wanted = rawQuery.trim().toLowerCase();
  if (wanted.isEmpty) return null;
  for (final alias in medicineAliases) {
    if (alias.typed == wanted) return alias.searched;
  }
  return null;
}
