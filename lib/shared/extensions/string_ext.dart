import 'package:collection/collection.dart';

extension StringExtension on String {
  String capitalize() {
    if (isEmpty) {
      return this;
    }
    return "${this[0].toUpperCase()}${substring(1)}";
  }
}

extension StringNullableExtension on String? {
  String? get normalizedText {
    final value = this?.trim();
    if (value == null || value.isEmpty) {
      return null;
    }

    final withoutBrackets = value.replaceAll('[', '').replaceAll(']', '');
    final normalized = withoutBrackets.replaceAll(RegExp(r'\s+'), ' ').trim();
    return normalized.isEmpty ? null : normalized;
  }
}

extension ListStringExtension on List<String?> {
  String get firstNonNullOrEmpty {
    return firstWhereOrNull((e) => e != null && e.trim().isNotEmpty) ?? '';
  }
}
