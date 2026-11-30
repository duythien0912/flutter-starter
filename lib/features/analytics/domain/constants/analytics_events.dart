// Event names are snake_case `object_action`; parameter keys are snake_case; enum values are kebab-case.

abstract class AnalyticsEvents {
  static const screenView = 'screen_view';
  static const dialogView = 'dialog_view';
  static const deeplinkOpen = 'deeplink_open';
  static const login = 'login';
  static const logout = 'logout';
  static const notificationOpen = 'notification_open';
  static const notificationPermissionResult = 'notification_permission_result';
  static const notificationTokenRegisterFail =
      'notification_token_register_fail';
  static const screenStateView = 'screen_state_view';
  static const screenRetry = 'screen_retry';

  static const patchPromptView = 'patch_prompt_view';
  static const patchPromptRestartClick = 'patch_prompt_restart_click';
  static const patchPromptDismiss = 'patch_prompt_dismiss';
  static const patchDownloadComplete = 'patch_download_complete';
  static const patchDownloadFail = 'patch_download_fail';
  static const appUpdateView = 'app_update_view';
  static const appUpdateClick = 'app_update_click';
}

abstract class AnalyticsParams {
  static const screenName = 'screen_name';
  static const featureId = 'feature_id';
  static const failReason = 'fail_reason';
  static const failType = 'fail_type';
  static const errorMessage = 'error_message';
  static const screenState = 'screen_state';
  static const retryMethod = 'retry_method';
  static const dialogName = 'dialog_name';
  static const deeplinkUrl = 'deeplink_url';
  static const patchNumber = 'patch_number';
  static const severity = 'severity';
  static const isForced = 'is_forced';
}

abstract class AnalyticsFailReasons {
  static const networkError = 'network-error';
  static const serverError = 'server-error';
  static const timeout = 'timeout';
}

abstract class AnalyticsFailTypes {
  static const systemError = 'system-error';
}

abstract class AnalyticsScreenStates {
  static const noNetwork = 'no-network';
  static const serverError = 'server-error';
}

abstract class AnalyticsRetryMethods {
  static const pullToRefresh = 'pull-to-refresh';
  static const retryButton = 'retry-button';
}

abstract class AnalyticsDialogNames {
  static const appUpdate = 'app-update';
}

abstract class AnalyticsNotificationTriggers {
  static const login = 'login';
  static const appOpen = 'app_open';
  static const appResume = 'app_resume';
  static const tokenRefresh = 'token_refresh';
}
