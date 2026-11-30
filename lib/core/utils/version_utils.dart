class VersionUtils {
  VersionUtils._();

  static bool isCurrentVersionLower(
    String currentVersion,
    String minimumVersion,
  ) {
    final current = _parse(currentVersion);
    final minimum = _parse(minimumVersion);

    if (current == null || minimum == null) return false;

    final length =
        current.length > minimum.length ? current.length : minimum.length;

    for (var i = 0; i < length; i++) {
      final c = i < current.length ? current[i] : 0;
      final m = i < minimum.length ? minimum[i] : 0;
      if (c < m) return true;
      if (c > m) return false;
    }
    return false;
  }

  static List<int>? _parse(String version) {
    try {
      return version.split('.').map((s) => int.parse(s.trim())).toList();
    } catch (_) {
      return null;
    }
  }
}
