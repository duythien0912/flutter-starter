import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_vi.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
      : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('vi')
  ];

  /// Tiêu đề ứng dụng
  ///
  /// In vi, this message translates to:
  /// **'App Starter'**
  String get appTitle;

  /// Nhãn tab trang chủ
  ///
  /// In vi, this message translates to:
  /// **'Trang chủ'**
  String get navHome;

  /// Nhãn tab cá nhân
  ///
  /// In vi, this message translates to:
  /// **'Cá nhân'**
  String get navProfile;

  /// Nhãn nút đóng
  ///
  /// In vi, this message translates to:
  /// **'Đóng'**
  String get commonClose;

  /// Nhãn nút quay lại
  ///
  /// In vi, this message translates to:
  /// **'Quay lại'**
  String get commonBack;

  /// Nút thử lại
  ///
  /// In vi, this message translates to:
  /// **'Thử lại'**
  String get retry;

  /// Tiêu đề trạng thái trống
  ///
  /// In vi, this message translates to:
  /// **'Chưa có dữ liệu'**
  String get emptySectionTitle;

  /// Nội dung trạng thái trống
  ///
  /// In vi, this message translates to:
  /// **'Nội dung sẽ được hiển thị tại đây.'**
  String get emptySectionContent;

  /// Tiêu đề trạng thái lỗi
  ///
  /// In vi, this message translates to:
  /// **'Chưa tải được'**
  String get errorSectionTitle;

  /// Nội dung trạng thái lỗi
  ///
  /// In vi, this message translates to:
  /// **'Bấm Thử lại hoặc kéo màn hình xuống.'**
  String get errorSectionContent;

  /// Banner khi có mạng trở lại
  ///
  /// In vi, this message translates to:
  /// **'Đã kết nối lại'**
  String get connectivityBackOnline;

  /// Banner khi mất mạng
  ///
  /// In vi, this message translates to:
  /// **'Không có kết nối mạng.'**
  String get connectivityOffline;

  /// Lỗi hết thời gian kết nối
  ///
  /// In vi, this message translates to:
  /// **'Hết thời gian kết nối - Vui lòng kiểm tra internet'**
  String get errorConnectionTimeout;

  /// Lỗi phiên đăng nhập hết hạn
  ///
  /// In vi, this message translates to:
  /// **'Phiên đăng nhập đã hết hạn - Vui lòng đăng nhập lại'**
  String get errorSessionExpired;

  /// Lỗi 404
  ///
  /// In vi, this message translates to:
  /// **'Không tìm thấy tài nguyên'**
  String get errorResourceNotFound;

  /// Lỗi 5xx
  ///
  /// In vi, this message translates to:
  /// **'Lỗi máy chủ - Vui lòng thử lại sau'**
  String get errorServerError;

  /// Lỗi chung
  ///
  /// In vi, this message translates to:
  /// **'Đã xảy ra lỗi. Vui lòng thử lại.'**
  String get errorGeneric;

  /// Yêu cầu bị hủy
  ///
  /// In vi, this message translates to:
  /// **'Yêu cầu đã bị hủy'**
  String get errorRequestCancelled;

  /// Không có internet
  ///
  /// In vi, this message translates to:
  /// **'Không có kết nối internet'**
  String get errorNoInternet;

  /// Lỗi mạng chung
  ///
  /// In vi, this message translates to:
  /// **'Đã xảy ra lỗi mạng'**
  String get errorNetworkGeneric;

  /// Tiêu đề trang lỗi điều hướng
  ///
  /// In vi, this message translates to:
  /// **'Không tìm thấy trang'**
  String get errorPageTitle;

  /// Nội dung trang lỗi điều hướng
  ///
  /// In vi, this message translates to:
  /// **'Rất tiếc, chúng tôi không tìm thấy trang bạn cần. Trang có thể đã được di chuyển hoặc xóa.'**
  String get errorPageMessage;

  /// Nhãn mã lỗi trang lỗi điều hướng
  ///
  /// In vi, this message translates to:
  /// **'LỖI 404'**
  String get errorPageBadge;

  /// Tiêu đề chi tiết lỗi
  ///
  /// In vi, this message translates to:
  /// **'Chi tiết lỗi:'**
  String get errorPageDetails;

  /// Nút về trang chủ
  ///
  /// In vi, this message translates to:
  /// **'Về trang chủ'**
  String get errorPageGoHome;

  /// Nút quay lại
  ///
  /// In vi, this message translates to:
  /// **'Quay lại'**
  String get errorPageGoBack;

  /// Tiêu đề lỗi webview
  ///
  /// In vi, this message translates to:
  /// **'Không tải được trang'**
  String get webviewLoadFailedTitle;

  /// Nội dung lỗi webview
  ///
  /// In vi, this message translates to:
  /// **'Đã xảy ra lỗi khi tải trang.'**
  String get webviewLoadFailedMessage;

  /// Thông báo bắt đầu tải xuống
  ///
  /// In vi, this message translates to:
  /// **'Đã bắt đầu tải xuống'**
  String get webviewDownloadStarted;

  /// Tiêu đề trang chủ
  ///
  /// In vi, this message translates to:
  /// **'Trang chủ'**
  String get homeTitle;

  /// Tiêu đề nhóm demo nút
  ///
  /// In vi, this message translates to:
  /// **'Nút bấm'**
  String get demoSectionButtons;

  /// Nút demo chính
  ///
  /// In vi, this message translates to:
  /// **'Nút chính'**
  String get demoButtonPrimary;

  /// Nút demo viền
  ///
  /// In vi, this message translates to:
  /// **'Nút viền'**
  String get demoButtonOutline;

  /// Tiêu đề nhóm demo overlay
  ///
  /// In vi, this message translates to:
  /// **'Hộp thoại và bảng'**
  String get demoSectionOverlays;

  /// Nút mở hộp thoại demo
  ///
  /// In vi, this message translates to:
  /// **'Mở hộp thoại'**
  String get demoShowDialog;

  /// Nút mở bottom sheet demo
  ///
  /// In vi, this message translates to:
  /// **'Mở bảng dưới'**
  String get demoShowSheet;

  /// Nút hiện toast demo
  ///
  /// In vi, this message translates to:
  /// **'Hiện thông báo nhanh'**
  String get demoShowToast;

  /// Tiêu đề hộp thoại demo
  ///
  /// In vi, this message translates to:
  /// **'Xác nhận'**
  String get demoDialogTitle;

  /// Nội dung hộp thoại demo
  ///
  /// In vi, this message translates to:
  /// **'Bạn có muốn tiếp tục không?'**
  String get demoDialogBody;

  /// Nút đồng ý hộp thoại demo
  ///
  /// In vi, this message translates to:
  /// **'Đồng ý'**
  String get demoDialogConfirm;

  /// Nút hủy hộp thoại demo
  ///
  /// In vi, this message translates to:
  /// **'Hủy'**
  String get demoDialogCancel;

  /// Tiêu đề bottom sheet demo
  ///
  /// In vi, this message translates to:
  /// **'Bảng dưới'**
  String get demoSheetTitle;

  /// Nội dung bottom sheet demo
  ///
  /// In vi, this message translates to:
  /// **'Nội dung bảng dưới nằm ở đây.'**
  String get demoSheetBody;

  /// Nội dung toast demo
  ///
  /// In vi, this message translates to:
  /// **'Đây là thông báo nhanh'**
  String get demoToastMessage;

  /// Tiêu đề nhóm demo trạng thái
  ///
  /// In vi, this message translates to:
  /// **'Trạng thái'**
  String get demoSectionStates;

  /// Tiêu đề nhóm demo shimmer
  ///
  /// In vi, this message translates to:
  /// **'Khung chờ'**
  String get demoSectionShimmer;

  /// Tiêu đề trang cá nhân
  ///
  /// In vi, this message translates to:
  /// **'Cá nhân'**
  String get profileTitle;

  /// Nhãn chọn ngôn ngữ
  ///
  /// In vi, this message translates to:
  /// **'Ngôn ngữ'**
  String get profileLanguage;

  /// Tên tiếng Việt
  ///
  /// In vi, this message translates to:
  /// **'Tiếng Việt'**
  String get profileLanguageVietnamese;

  /// Tên tiếng Anh
  ///
  /// In vi, this message translates to:
  /// **'English'**
  String get profileLanguageEnglish;

  /// Phiên bản ứng dụng
  ///
  /// In vi, this message translates to:
  /// **'Phiên bản {version}'**
  String profileVersion(String version);

  /// Nút mở webview demo
  ///
  /// In vi, this message translates to:
  /// **'Mở trang web'**
  String get profileOpenWebview;

  /// Tiêu đề lớp phủ bắt buộc cập nhật
  ///
  /// In vi, this message translates to:
  /// **'Cần cập nhật ứng dụng'**
  String get forceUpdateTitle;

  /// Nội dung lớp phủ bắt buộc cập nhật
  ///
  /// In vi, this message translates to:
  /// **'Phiên bản hiện tại không còn được hỗ trợ. Vui lòng cập nhật ứng dụng để tiếp tục sử dụng.'**
  String get forceUpdateMessage;

  /// Nút mở cửa hàng ứng dụng để cập nhật
  ///
  /// In vi, this message translates to:
  /// **'Cập nhật ngay'**
  String get forceUpdateButton;

  /// Tiêu đề lớp phủ bản vá bắt buộc
  ///
  /// In vi, this message translates to:
  /// **'Cập nhật quan trọng'**
  String get codePushCriticalTitle;

  /// Nội dung lớp phủ bản vá bắt buộc
  ///
  /// In vi, this message translates to:
  /// **'Một bản cập nhật quan trọng đã sẵn sàng. Vui lòng khởi động lại ứng dụng để tiếp tục.'**
  String get codePushCriticalMessage;

  /// Tiêu đề hộp thoại bản vá khuyến nghị
  ///
  /// In vi, this message translates to:
  /// **'Có bản cập nhật mới'**
  String get codePushRecommendedTitle;

  /// Nội dung hộp thoại bản vá khuyến nghị
  ///
  /// In vi, this message translates to:
  /// **'Một bản cập nhật mới đã sẵn sàng. Khởi động lại ứng dụng để áp dụng ngay.'**
  String get codePushRecommendedMessage;

  /// Nút khởi động lại để áp dụng bản vá
  ///
  /// In vi, this message translates to:
  /// **'Khởi động lại'**
  String get codePushRestartButton;

  /// Nút bỏ qua hộp thoại bản vá trong phiên này
  ///
  /// In vi, this message translates to:
  /// **'Để sau'**
  String get codePushLaterButton;

  /// Hiển thị thay cho nút khởi động lại khi ứng dụng không tự khởi động lại được
  ///
  /// In vi, this message translates to:
  /// **'Vui lòng đóng ứng dụng và mở lại để hoàn tất cập nhật.'**
  String get codePushManualRestartMessage;

  /// Nút hủy
  ///
  /// In vi, this message translates to:
  /// **'Hủy'**
  String get cancel;

  /// Nút xác nhận
  ///
  /// In vi, this message translates to:
  /// **'Xác nhận'**
  String get confirm;

  /// Thông báo sau khi kéo để làm mới thành công
  ///
  /// In vi, this message translates to:
  /// **'Dữ liệu đã được cập nhật mới'**
  String get commonDataUpdated;

  /// Lỗi đăng nhập thất bại
  ///
  /// In vi, this message translates to:
  /// **'Đăng nhập thất bại. Vui lòng thử lại.'**
  String get errorFailedToLogin;

  /// Lỗi làm mới token thất bại
  ///
  /// In vi, this message translates to:
  /// **'Làm mới phiên đăng nhập thất bại. Vui lòng thử lại.'**
  String get errorFailedToRefreshToken;

  /// Tiêu đề trang đăng nhập
  ///
  /// In vi, this message translates to:
  /// **'Đăng nhập'**
  String get loginTitle;

  /// Phụ đề trang đăng nhập
  ///
  /// In vi, this message translates to:
  /// **'Nhập số điện thoại đang sử dụng để tiếp tục'**
  String get loginSubtitle;

  /// Nhãn ô nhập số điện thoại
  ///
  /// In vi, this message translates to:
  /// **'Số điện thoại'**
  String get loginPhoneLabel;

  /// Placeholder ô nhập số điện thoại
  ///
  /// In vi, this message translates to:
  /// **'Nhập số điện thoại'**
  String get loginPhoneHint;

  /// Nút tiếp tục đăng nhập
  ///
  /// In vi, this message translates to:
  /// **'Tiếp tục'**
  String get loginContinue;

  /// Lỗi số điện thoại chưa đúng
  ///
  /// In vi, this message translates to:
  /// **'Số điện thoại chưa đúng'**
  String get phoneInvalid;

  /// Tiêu đề trang OTP
  ///
  /// In vi, this message translates to:
  /// **'Nhập mã xác thực'**
  String get otpTitle;

  /// Phụ đề trang OTP
  ///
  /// In vi, this message translates to:
  /// **'Mã xác thực 6 số được gửi đến số điện thoại'**
  String get otpSubtitle;

  /// Lỗi OTP sai
  ///
  /// In vi, this message translates to:
  /// **'Mã xác thực không chính xác. Vui lòng thử lại.'**
  String get otpError;

  /// Lỗi yêu cầu OTP quá nhiều lần
  ///
  /// In vi, this message translates to:
  /// **'Bạn đã yêu cầu xác thực quá nhiều lần. Vui lòng thử lại sau.'**
  String get otpRateLimitExceeded;

  /// Nút gửi lại OTP
  ///
  /// In vi, this message translates to:
  /// **'Gửi lại'**
  String get otpResend;

  /// Nhãn đếm ngược gửi lại OTP
  ///
  /// In vi, this message translates to:
  /// **'Gửi lại mã xác thực sau: '**
  String get otpResendTimer;

  /// Chữ khi đang gửi lại OTP
  ///
  /// In vi, this message translates to:
  /// **'Đang gửi lại mã xác thực...'**
  String get otpResending;

  /// Toast gửi lại OTP thành công
  ///
  /// In vi, this message translates to:
  /// **'Đã gửi lại mã xác thực thành công!'**
  String get otpResendSuccess;

  /// Tiêu đề hộp thoại đang xác thực OTP
  ///
  /// In vi, this message translates to:
  /// **'Đang xác thực'**
  String get otpVerifyingTitle;

  /// Xác nhận khi quay lại lúc đang xác thực OTP
  ///
  /// In vi, this message translates to:
  /// **'Hệ thống đang xác thực mã. Bạn có chắc muốn quay lại?'**
  String get otpVerifyingBackConfirm;

  /// Tiêu đề hộp thoại đăng xuất
  ///
  /// In vi, this message translates to:
  /// **'Đăng xuất?'**
  String get logoutDialogTitle;

  /// Nội dung hộp thoại đăng xuất
  ///
  /// In vi, this message translates to:
  /// **'Bạn có chắc muốn đăng xuất khỏi tài khoản này?'**
  String get logoutDialogMessage;

  /// Mục đăng xuất trong trang cá nhân
  ///
  /// In vi, this message translates to:
  /// **'Đăng xuất'**
  String get profileLogout;

  /// Mục cài đặt trong trang cá nhân
  ///
  /// In vi, this message translates to:
  /// **'Cài đặt'**
  String get profileSettings;

  /// Tiêu đề trang cài đặt
  ///
  /// In vi, this message translates to:
  /// **'Cài đặt'**
  String get settingsTitle;

  /// Nhóm thông báo trong cài đặt
  ///
  /// In vi, this message translates to:
  /// **'Thông báo'**
  String get settingsNotifications;

  /// Công tắc thông báo đẩy
  ///
  /// In vi, this message translates to:
  /// **'Nhận thông báo đẩy'**
  String get settingsNotificationsToggle;

  /// Lỗi khi đổi cài đặt thông báo
  ///
  /// In vi, this message translates to:
  /// **'Không thể cập nhật cài đặt thông báo.'**
  String get settingsNotificationsError;

  /// Mục xóa tài khoản
  ///
  /// In vi, this message translates to:
  /// **'Xóa tài khoản'**
  String get settingsDeleteAccount;

  /// Mô tả xóa tài khoản
  ///
  /// In vi, this message translates to:
  /// **'Tài khoản và dữ liệu của bạn sẽ bị xóa. Hãy cho chúng tôi biết lý do ra đi.'**
  String get settingsDeleteAccountMessage;

  /// Placeholder lý do xóa tài khoản
  ///
  /// In vi, this message translates to:
  /// **'Lý do xóa tài khoản'**
  String get settingsDeleteAccountHint;

  /// Nút xác nhận xóa tài khoản
  ///
  /// In vi, this message translates to:
  /// **'Xóa tài khoản'**
  String get settingsDeleteAccountConfirm;

  /// Tiêu đề màn thông báo
  ///
  /// In vi, this message translates to:
  /// **'Thông báo'**
  String get notificationsTitle;

  /// Nút đánh dấu đã đọc tất cả
  ///
  /// In vi, this message translates to:
  /// **'Đã xem'**
  String get notificationsMarkAllRead;

  /// Toast đánh dấu đã đọc thành công
  ///
  /// In vi, this message translates to:
  /// **'Đánh dấu đã đọc tất cả thành công.'**
  String get notificationsMarkAllReadSuccess;

  /// Toast đánh dấu đã đọc thất bại
  ///
  /// In vi, this message translates to:
  /// **'Không thể đánh dấu đã đọc tất cả.'**
  String get notificationsMarkAllReadFailed;

  /// Tiêu đề trạng thái rỗng của thông báo
  ///
  /// In vi, this message translates to:
  /// **'Bạn chưa có thông báo nào'**
  String get notificationsEmptyTitle;

  /// Mô tả trạng thái rỗng của thông báo
  ///
  /// In vi, this message translates to:
  /// **'Thông tin mới sẽ xuất hiện tại đây.'**
  String get notificationsEmptyMessage;

  /// Tiêu đề thẻ nhắc bật thông báo
  ///
  /// In vi, this message translates to:
  /// **'Đừng bỏ lỡ điều gì'**
  String get notificationsRemindTitle;

  /// Nội dung thẻ nhắc bật thông báo
  ///
  /// In vi, this message translates to:
  /// **'Bật thông báo để nhận cập nhật mới nhất.'**
  String get notificationsRemindMessage;

  /// Nút bật thông báo trên thẻ nhắc
  ///
  /// In vi, this message translates to:
  /// **'Bật'**
  String get notificationsRemindEnable;

  /// Thời gian: vừa xong
  ///
  /// In vi, this message translates to:
  /// **'Vừa xong'**
  String get timeJustNow;

  /// Thời gian: số phút trước
  ///
  /// In vi, this message translates to:
  /// **'{count} phút trước'**
  String timeMinutesAgo(int count);

  /// Thời gian: số giờ trước
  ///
  /// In vi, this message translates to:
  /// **'{count} giờ trước'**
  String timeHoursAgo(int count);

  /// Thời gian: hôm qua
  ///
  /// In vi, this message translates to:
  /// **'Hôm qua'**
  String get timeYesterday;

  /// Thời gian: số ngày trước
  ///
  /// In vi, this message translates to:
  /// **'{count} ngày trước'**
  String timeDaysAgo(int count);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'vi'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'vi':
      return AppLocalizationsVi();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
