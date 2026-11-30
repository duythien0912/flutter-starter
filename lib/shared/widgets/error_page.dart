import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:app_starter/l10n/app_localizations.dart';
import 'package:app_starter/shared/styles/color.dart';
import 'package:app_starter/shared/styles/text_style.dart';
import 'package:app_starter/shared/widgets/wbutton.dart';

class WErrorPage extends StatelessWidget {
  final Exception? error;
  final VoidCallback? onBackToHome;

  const WErrorPage({
    super.key,
    this.error,
    this.onBackToHome,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      backgroundColor: WColors.background,
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 24.w),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Spacer(flex: 2),
              _buildErrorIllustration(),
              SizedBox(height: 32.h),
              _buildErrorCodeBadge(l10n),
              SizedBox(height: 16.h),
              Text(
                l10n.errorPageTitle,
                style: WTextStyle.headingMedium,
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 12.h),
              Text(
                l10n.errorPageMessage,
                style: WTextStyle.bodyMedium.copyWith(
                  color: WColors.slate500,
                ),
                textAlign: TextAlign.center,
              ),
              if (error != null) ...[
                SizedBox(height: 16.h),
                _buildErrorDetails(l10n),
              ],
              const Spacer(flex: 3),
              _buildActionButtons(context, l10n),
              SizedBox(height: 32.h),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildErrorIllustration() {
    return Container(
      width: 160.w,
      height: 160.w,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            WColors.red50,
            WColors.red100.withValues(alpha: 0.5),
          ],
        ),
        borderRadius: BorderRadius.circular(32.r),
      ),
      child: Center(
        child: Container(
          width: 100.w,
          height: 100.w,
          decoration: BoxDecoration(
            color: WColors.white,
            borderRadius: BorderRadius.circular(24.r),
            boxShadow: [
              BoxShadow(
                color: WColors.red200.withValues(alpha: 0.5),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Center(
            child: Icon(
              Icons.error_outline_rounded,
              size: 48.sp,
              color: WColors.primary,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildErrorCodeBadge(AppLocalizations l10n) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
      decoration: BoxDecoration(
        color: WColors.red50,
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(
          color: WColors.red200,
          width: 1,
        ),
      ),
      child: Text(
        l10n.errorPageBadge,
        style: WTextStyle.labelSmall.copyWith(
          color: WColors.red600,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildErrorDetails(AppLocalizations l10n) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: WColors.slate100,
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.errorPageDetails,
            style: WTextStyle.labelSmall.copyWith(
              color: WColors.slate600,
            ),
          ),
          SizedBox(height: 8.h),
          Text(
            error.toString(),
            style: WTextStyle.bodySmall.copyWith(
              color: WColors.slate500,
            ),
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(BuildContext context, AppLocalizations l10n) {
    return Column(
      children: [
        WButton(
          onPressed: onBackToHome ?? () => context.go('/home'),
          text: l10n.errorPageGoHome,
          isFullWidth: true,
        ),
        SizedBox(height: 24.h),
        WButtonText(
          onPressed: () => context.pop(),
          text: l10n.errorPageGoBack,
        ),
      ],
    );
  }
}
