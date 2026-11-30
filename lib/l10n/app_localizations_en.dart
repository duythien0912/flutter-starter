// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'App Starter';

  @override
  String get navHome => 'Home';

  @override
  String get navProfile => 'Profile';

  @override
  String get commonClose => 'Close';

  @override
  String get commonBack => 'Back';

  @override
  String get retry => 'Retry';

  @override
  String get emptySectionTitle => 'Nothing here yet';

  @override
  String get emptySectionContent => 'Content will show up here.';

  @override
  String get errorSectionTitle => 'Couldn\'t load';

  @override
  String get errorSectionContent => 'Tap Retry or pull down to refresh.';

  @override
  String get connectivityBackOnline => 'Back online';

  @override
  String get connectivityOffline => 'No network connection.';

  @override
  String get errorConnectionTimeout =>
      'Connection timeout - Please check your internet';

  @override
  String get errorSessionExpired => 'Session expired - Please login again';

  @override
  String get errorResourceNotFound => 'Resource not found';

  @override
  String get errorServerError => 'Server error - Please try again later';

  @override
  String get errorGeneric => 'An error occurred';

  @override
  String get errorRequestCancelled => 'Request cancelled';

  @override
  String get errorNoInternet => 'No internet connection';

  @override
  String get errorNetworkGeneric => 'Network error occurred';

  @override
  String get errorPageTitle => 'Page not found';

  @override
  String get errorPageMessage =>
      'Sorry, we couldn\'t find the page you\'re looking for. It might have been moved or deleted.';

  @override
  String get errorPageBadge => '404 ERROR';

  @override
  String get errorPageDetails => 'Error details:';

  @override
  String get errorPageGoHome => 'Go to home';

  @override
  String get errorPageGoBack => 'Go back';

  @override
  String get webviewLoadFailedTitle => 'Failed to load page';

  @override
  String get webviewLoadFailedMessage =>
      'An error occurred while loading the page.';

  @override
  String get webviewDownloadStarted => 'Download started';

  @override
  String get homeTitle => 'Home';

  @override
  String get demoSectionButtons => 'Buttons';

  @override
  String get demoButtonPrimary => 'Primary button';

  @override
  String get demoButtonOutline => 'Outline button';

  @override
  String get demoSectionOverlays => 'Dialogs and sheets';

  @override
  String get demoShowDialog => 'Show dialog';

  @override
  String get demoShowSheet => 'Show bottom sheet';

  @override
  String get demoShowToast => 'Show toast';

  @override
  String get demoDialogTitle => 'Confirm';

  @override
  String get demoDialogBody => 'Do you want to continue?';

  @override
  String get demoDialogConfirm => 'OK';

  @override
  String get demoDialogCancel => 'Cancel';

  @override
  String get demoSheetTitle => 'Bottom sheet';

  @override
  String get demoSheetBody => 'The bottom sheet content goes here.';

  @override
  String get demoToastMessage => 'This is a toast';

  @override
  String get demoSectionStates => 'States';

  @override
  String get demoSectionShimmer => 'Shimmer';

  @override
  String get profileTitle => 'Profile';

  @override
  String get profileLanguage => 'Language';

  @override
  String get profileLanguageVietnamese => 'Tiếng Việt';

  @override
  String get profileLanguageEnglish => 'English';

  @override
  String profileVersion(String version) {
    return 'Version $version';
  }

  @override
  String get profileOpenWebview => 'Open web page';

  @override
  String get forceUpdateTitle => 'Update required';

  @override
  String get forceUpdateMessage =>
      'This version is no longer supported. Please update the app to keep using it.';

  @override
  String get forceUpdateButton => 'Update now';

  @override
  String get codePushCriticalTitle => 'Critical update';

  @override
  String get codePushCriticalMessage =>
      'An important update is ready. Please restart the app to continue.';

  @override
  String get codePushRecommendedTitle => 'Update available';

  @override
  String get codePushRecommendedMessage =>
      'A new update is ready. Restart the app to apply it now.';

  @override
  String get codePushRestartButton => 'Restart now';

  @override
  String get codePushLaterButton => 'Later';

  @override
  String get codePushManualRestartMessage =>
      'Please close the app completely and reopen it to finish updating.';

  @override
  String get cancel => 'Cancel';

  @override
  String get confirm => 'Confirm';

  @override
  String get commonDataUpdated => 'Data has been updated';

  @override
  String get errorFailedToLogin => 'Failed to login. Please try again.';

  @override
  String get errorFailedToRefreshToken =>
      'Failed to refresh the session. Please try again.';

  @override
  String get loginTitle => 'Sign in';

  @override
  String get loginSubtitle => 'Enter your phone number to continue';

  @override
  String get loginPhoneLabel => 'Phone number';

  @override
  String get loginPhoneHint => 'Enter phone number';

  @override
  String get loginContinue => 'Continue';

  @override
  String get phoneInvalid => 'Invalid phone number';

  @override
  String get otpTitle => 'Enter verification code';

  @override
  String get otpSubtitle => 'A 6-digit code was sent to the phone number';

  @override
  String get otpError => 'Incorrect code. Please try again.';

  @override
  String get otpRateLimitExceeded =>
      'Too many verification requests. Please try again later.';

  @override
  String get otpResend => 'Resend';

  @override
  String get otpResendTimer => 'Resend code in: ';

  @override
  String get otpResending => 'Resending the code...';

  @override
  String get otpResendSuccess => 'Code resent successfully!';

  @override
  String get otpVerifyingTitle => 'Verifying';

  @override
  String get otpVerifyingBackConfirm =>
      'The code is being verified. Are you sure you want to go back?';

  @override
  String get logoutDialogTitle => 'Sign out?';

  @override
  String get logoutDialogMessage =>
      'Are you sure you want to sign out of this account?';

  @override
  String get profileLogout => 'Sign out';

  @override
  String get profileSettings => 'Settings';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsNotifications => 'Notifications';

  @override
  String get settingsNotificationsToggle => 'Receive push notifications';

  @override
  String get settingsNotificationsError =>
      'Could not update the notification setting.';

  @override
  String get settingsDeleteAccount => 'Delete account';

  @override
  String get settingsDeleteAccountMessage =>
      'Your account and data will be deleted. Tell us why you are leaving.';

  @override
  String get settingsDeleteAccountHint => 'Reason for deleting';

  @override
  String get settingsDeleteAccountConfirm => 'Delete account';

  @override
  String get notificationsTitle => 'Notifications';

  @override
  String get notificationsMarkAllRead => 'Mark all read';

  @override
  String get notificationsMarkAllReadSuccess => 'Marked all as read.';

  @override
  String get notificationsMarkAllReadFailed => 'Couldn\'t mark all as read.';

  @override
  String get notificationsEmptyTitle => 'You have no notifications yet';

  @override
  String get notificationsEmptyMessage => 'New updates will show up here.';

  @override
  String get notificationsRemindTitle => 'Don\'t miss a thing';

  @override
  String get notificationsRemindMessage =>
      'Turn on notifications to get the latest updates.';

  @override
  String get notificationsRemindEnable => 'Turn on';

  @override
  String get timeJustNow => 'Just now';

  @override
  String timeMinutesAgo(int count) {
    return '$count min ago';
  }

  @override
  String timeHoursAgo(int count) {
    return '$count h ago';
  }

  @override
  String get timeYesterday => 'Yesterday';

  @override
  String timeDaysAgo(int count) {
    return '$count d ago';
  }
}
