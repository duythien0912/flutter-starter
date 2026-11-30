import 'dart:convert';

import 'package:equatable/equatable.dart';

import 'patch_severity.dart';

class PatchConfig extends Equatable {
  const PatchConfig({required this.severity, required this.minPatch});

  final PatchSeverity severity;
  final int minPatch;

  static const fallback =
      PatchConfig(severity: PatchSeverity.silent, minPatch: 0);

  static PatchConfig fromRawJson(String? raw) {
    if (raw == null || raw.isEmpty) return fallback;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return fallback;
      final severity = PatchSeverity.fromJson(decoded['severity'] as String?);
      final minPatchRaw = decoded['min_patch'];
      final minPatch = minPatchRaw is int
          ? minPatchRaw
          : minPatchRaw is num
              ? minPatchRaw.toInt()
              : 0;
      return PatchConfig(severity: severity, minPatch: minPatch);
    } catch (_) {
      return fallback;
    }
  }

  @override
  List<Object?> get props => [severity, minPatch];
}
