class AppRoutes {
  AppRoutes._();

  static const String splash = '/';
  static const String login = '/login';
  static const String otpConfirm = '/otp-confirm';

  static const String home = '/home';
  static const String profile = '/profile';

  static const String settings = '/settings';
  static const String notifications = '/notifications';
  static const String webview = '/webview';

  static const Set<String> shellRootPaths = <String>{
    home,
    profile,
  };

  static bool isShellRootLocation(String location) {
    final Uri? uri = Uri.tryParse(location);
    final String path = uri?.path ?? location;
    return shellRootPaths.contains(path);
  }
}
