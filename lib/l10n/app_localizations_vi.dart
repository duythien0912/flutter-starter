// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Vietnamese (`vi`).
class AppLocalizationsVi extends AppLocalizations {
  AppLocalizationsVi([String locale = 'vi']) : super(locale);

  @override
  String get appTitle => 'App Starter';

  @override
  String get navHome => 'Trang chủ';

  @override
  String get navProfile => 'Cá nhân';

  @override
  String get commonClose => 'Đóng';

  @override
  String get commonBack => 'Quay lại';

  @override
  String get retry => 'Thử lại';

  @override
  String get emptySectionTitle => 'Chưa có dữ liệu';

  @override
  String get emptySectionContent => 'Nội dung sẽ được hiển thị tại đây.';

  @override
  String get errorSectionTitle => 'Chưa tải được';

  @override
  String get errorSectionContent => 'Bấm Thử lại hoặc kéo màn hình xuống.';

  @override
  String get connectivityBackOnline => 'Đã kết nối lại';

  @override
  String get connectivityOffline => 'Không có kết nối mạng.';

  @override
  String get errorConnectionTimeout =>
      'Hết thời gian kết nối - Vui lòng kiểm tra internet';

  @override
  String get errorSessionExpired =>
      'Phiên đăng nhập đã hết hạn - Vui lòng đăng nhập lại';

  @override
  String get errorResourceNotFound => 'Không tìm thấy tài nguyên';

  @override
  String get errorServerError => 'Lỗi máy chủ - Vui lòng thử lại sau';

  @override
  String get errorGeneric => 'Đã xảy ra lỗi. Vui lòng thử lại.';

  @override
  String get errorRequestCancelled => 'Yêu cầu đã bị hủy';

  @override
  String get errorNoInternet => 'Không có kết nối internet';

  @override
  String get errorNetworkGeneric => 'Đã xảy ra lỗi mạng';

  @override
  String get errorPageTitle => 'Không tìm thấy trang';

  @override
  String get errorPageMessage =>
      'Rất tiếc, chúng tôi không tìm thấy trang bạn cần. Trang có thể đã được di chuyển hoặc xóa.';

  @override
  String get errorPageBadge => 'LỖI 404';

  @override
  String get errorPageDetails => 'Chi tiết lỗi:';

  @override
  String get errorPageGoHome => 'Về trang chủ';

  @override
  String get errorPageGoBack => 'Quay lại';

  @override
  String get webviewLoadFailedTitle => 'Không tải được trang';

  @override
  String get webviewLoadFailedMessage => 'Đã xảy ra lỗi khi tải trang.';

  @override
  String get webviewDownloadStarted => 'Đã bắt đầu tải xuống';

  @override
  String get homeTitle => 'Trang chủ';

  @override
  String get demoSectionButtons => 'Nút bấm';

  @override
  String get demoButtonPrimary => 'Nút chính';

  @override
  String get demoButtonOutline => 'Nút viền';

  @override
  String get demoSectionOverlays => 'Hộp thoại và bảng';

  @override
  String get demoShowDialog => 'Mở hộp thoại';

  @override
  String get demoShowSheet => 'Mở bảng dưới';

  @override
  String get demoShowToast => 'Hiện thông báo nhanh';

  @override
  String get demoDialogTitle => 'Xác nhận';

  @override
  String get demoDialogBody => 'Bạn có muốn tiếp tục không?';

  @override
  String get demoDialogConfirm => 'Đồng ý';

  @override
  String get demoDialogCancel => 'Hủy';

  @override
  String get demoSheetTitle => 'Bảng dưới';

  @override
  String get demoSheetBody => 'Nội dung bảng dưới nằm ở đây.';

  @override
  String get demoToastMessage => 'Đây là thông báo nhanh';

  @override
  String get demoSectionStates => 'Trạng thái';

  @override
  String get demoSectionShimmer => 'Khung chờ';

  @override
  String get profileTitle => 'Cá nhân';

  @override
  String get profileLanguage => 'Ngôn ngữ';

  @override
  String get profileLanguageVietnamese => 'Tiếng Việt';

  @override
  String get profileLanguageEnglish => 'English';

  @override
  String profileVersion(String version) {
    return 'Phiên bản $version';
  }

  @override
  String get profileOpenWebview => 'Mở trang web';

  @override
  String get forceUpdateTitle => 'Cần cập nhật ứng dụng';

  @override
  String get forceUpdateMessage =>
      'Phiên bản hiện tại không còn được hỗ trợ. Vui lòng cập nhật ứng dụng để tiếp tục sử dụng.';

  @override
  String get forceUpdateButton => 'Cập nhật ngay';

  @override
  String get codePushCriticalTitle => 'Cập nhật quan trọng';

  @override
  String get codePushCriticalMessage =>
      'Một bản cập nhật quan trọng đã sẵn sàng. Vui lòng khởi động lại ứng dụng để tiếp tục.';

  @override
  String get codePushRecommendedTitle => 'Có bản cập nhật mới';

  @override
  String get codePushRecommendedMessage =>
      'Một bản cập nhật mới đã sẵn sàng. Khởi động lại ứng dụng để áp dụng ngay.';

  @override
  String get codePushRestartButton => 'Khởi động lại';

  @override
  String get codePushLaterButton => 'Để sau';

  @override
  String get codePushManualRestartMessage =>
      'Vui lòng đóng ứng dụng và mở lại để hoàn tất cập nhật.';

  @override
  String get cancel => 'Hủy';

  @override
  String get confirm => 'Xác nhận';

  @override
  String get commonDataUpdated => 'Dữ liệu đã được cập nhật mới';

  @override
  String get errorFailedToLogin => 'Đăng nhập thất bại. Vui lòng thử lại.';

  @override
  String get errorFailedToRefreshToken =>
      'Làm mới phiên đăng nhập thất bại. Vui lòng thử lại.';

  @override
  String get loginTitle => 'Đăng nhập';

  @override
  String get loginSubtitle => 'Nhập số điện thoại đang sử dụng để tiếp tục';

  @override
  String get loginPhoneLabel => 'Số điện thoại';

  @override
  String get loginPhoneHint => 'Nhập số điện thoại';

  @override
  String get loginContinue => 'Tiếp tục';

  @override
  String get phoneInvalid => 'Số điện thoại chưa đúng';

  @override
  String get otpTitle => 'Nhập mã xác thực';

  @override
  String get otpSubtitle => 'Mã xác thực 6 số được gửi đến số điện thoại';

  @override
  String get otpError => 'Mã xác thực không chính xác. Vui lòng thử lại.';

  @override
  String get otpRateLimitExceeded =>
      'Bạn đã yêu cầu xác thực quá nhiều lần. Vui lòng thử lại sau.';

  @override
  String get otpResend => 'Gửi lại';

  @override
  String get otpResendTimer => 'Gửi lại mã xác thực sau: ';

  @override
  String get otpResending => 'Đang gửi lại mã xác thực...';

  @override
  String get otpResendSuccess => 'Đã gửi lại mã xác thực thành công!';

  @override
  String get otpVerifyingTitle => 'Đang xác thực';

  @override
  String get otpVerifyingBackConfirm =>
      'Hệ thống đang xác thực mã. Bạn có chắc muốn quay lại?';

  @override
  String get logoutDialogTitle => 'Đăng xuất?';

  @override
  String get logoutDialogMessage =>
      'Bạn có chắc muốn đăng xuất khỏi tài khoản này?';

  @override
  String get profileLogout => 'Đăng xuất';

  @override
  String get profileSettings => 'Cài đặt';

  @override
  String get settingsTitle => 'Cài đặt';

  @override
  String get settingsNotifications => 'Thông báo';

  @override
  String get settingsNotificationsToggle => 'Nhận thông báo đẩy';

  @override
  String get settingsNotificationsError =>
      'Không thể cập nhật cài đặt thông báo.';

  @override
  String get settingsDeleteAccount => 'Xóa tài khoản';

  @override
  String get settingsDeleteAccountMessage =>
      'Tài khoản và dữ liệu của bạn sẽ bị xóa. Hãy cho chúng tôi biết lý do ra đi.';

  @override
  String get settingsDeleteAccountHint => 'Lý do xóa tài khoản';

  @override
  String get settingsDeleteAccountConfirm => 'Xóa tài khoản';

  @override
  String get notificationsTitle => 'Thông báo';

  @override
  String get notificationsMarkAllRead => 'Đã xem';

  @override
  String get notificationsMarkAllReadSuccess =>
      'Đánh dấu đã đọc tất cả thành công.';

  @override
  String get notificationsMarkAllReadFailed =>
      'Không thể đánh dấu đã đọc tất cả.';

  @override
  String get notificationsEmptyTitle => 'Bạn chưa có thông báo nào';

  @override
  String get notificationsEmptyMessage => 'Thông tin mới sẽ xuất hiện tại đây.';

  @override
  String get notificationsRemindTitle => 'Đừng bỏ lỡ điều gì';

  @override
  String get notificationsRemindMessage =>
      'Bật thông báo để nhận cập nhật mới nhất.';

  @override
  String get notificationsRemindEnable => 'Bật';

  @override
  String get timeJustNow => 'Vừa xong';

  @override
  String timeMinutesAgo(int count) {
    return '$count phút trước';
  }

  @override
  String timeHoursAgo(int count) {
    return '$count giờ trước';
  }

  @override
  String get timeYesterday => 'Hôm qua';

  @override
  String timeDaysAgo(int count) {
    return '$count ngày trước';
  }
}
