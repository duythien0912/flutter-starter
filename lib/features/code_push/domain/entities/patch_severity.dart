enum PatchSeverity {
  silent,
  recommended,
  critical;

  static PatchSeverity fromJson(String? value) {
    switch (value) {
      case 'critical':
        return PatchSeverity.critical;
      case 'recommended':
        return PatchSeverity.recommended;
      case 'silent':
      default:
        return PatchSeverity.silent;
    }
  }
}
