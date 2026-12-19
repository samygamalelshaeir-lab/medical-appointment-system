import 'dart:convert';

import 'favourites_platform_stub.dart'
    if (dart.library.html) 'favourites_platform_web.dart' as platform;

/// One medicine a person chose to keep, small enough to sit on the device.
class SavedMedicine {
  final String setId;
  final String name;
  final String genericName;

  const SavedMedicine({
    required this.setId,
    required this.name,
    required this.genericName,
  });

  Map<String, dynamic> toJson() => {
        'setId': setId,
        'name': name,
        'genericName': genericName,
      };

  static SavedMedicine? fromJson(dynamic value) {
    if (value is! Map) return null;
    final setId = value['setId'];
    final name = value['name'];
    if (setId is! String || name is! String || setId.isEmpty) return null;
    final generic = value['genericName'];
    return SavedMedicine(
      setId: setId,
      name: name,
      genericName: generic is String ? generic : '',
    );
  }
}

/// The medicines a person saved, kept on their own device.
///
/// No new collection and no account: the list lives in the browser's local
/// storage on the web build, and in memory on a build with no storage. It is a
/// short list of names, not medical records, so it stays where the person is.
class FavouritesStore {
  const FavouritesStore._();

  static const String storageKey = 'teblix_saved_medicines';
  static const int maxSaved = 30;

  static Future<List<SavedMedicine>> load() async {
    final raw = await platform.readValue(storageKey);
    if (raw == null || raw.isEmpty) return <SavedMedicine>[];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return <SavedMedicine>[];
      return decoded
          .map(SavedMedicine.fromJson)
          .whereType<SavedMedicine>()
          .toList();
    } on FormatException {
      return <SavedMedicine>[];
    }
  }

  static Future<void> _write(List<SavedMedicine> items) {
    return platform.writeValue(
      storageKey,
      jsonEncode(items.map((item) => item.toJson()).toList()),
    );
  }

  /// Adds [medicine] to the front of the list, or removes it when it is there.
  static Future<List<SavedMedicine>> toggle(SavedMedicine medicine) async {
    final items = await load();
    final existing = items.indexWhere((item) => item.setId == medicine.setId);
    if (existing >= 0) {
      items.removeAt(existing);
    } else {
      items.insert(0, medicine);
      if (items.length > maxSaved) items.removeRange(maxSaved, items.length);
    }
    await _write(items);
    return items;
  }

  static Future<List<SavedMedicine>> remove(String setId) async {
    final items = await load();
    items.removeWhere((item) => item.setId == setId);
    await _write(items);
    return items;
  }
}
