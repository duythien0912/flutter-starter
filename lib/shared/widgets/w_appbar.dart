import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:app_starter/shared/styles/color.dart';
import 'package:app_starter/shared/styles/text_style.dart';

abstract final class AppBarKeys {
  static const back = 'app-bar-back';
}

class WAppBar extends StatelessWidget implements PreferredSizeWidget {
  const WAppBar({
    super.key,
    required this.title,
    this.onBackPressed,
    this.showBackButton = true,
    this.actions,
  });

  final String title;

  final VoidCallback? onBackPressed;

  final bool showBackButton;

  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      flexibleSpace: const _AppBarBackground(),
      leading:
          showBackButton ? _AppBarBackButton(onPressed: onBackPressed) : null,
      title: Text(
        title,
        style: WTextStyle.bodyLarge
            .copyWith(
              color: WColors.textPrimary,
              fontWeight: FontWeight.w600,
            )
            .bold,
      ),
      centerTitle: true,
      actions: actions,
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}

class _AppBarBackground extends StatelessWidget {
  const _AppBarBackground();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(color: WColors.orange10),
    );
  }
}

class _AppBarBackButton extends StatelessWidget {
  const _AppBarBackButton({this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      identifier: AppBarKeys.back,
      child: IconButton(
        iconSize: 28.sp,
        padding: EdgeInsets.zero,
        style: IconButton.styleFrom(
          splashFactory: NoSplash.splashFactory,
        ),
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
        hoverColor: Colors.transparent,
        constraints: const BoxConstraints(),
        icon: Container(
          width: 28.sp,
          height: 28.sp,
          decoration: const ShapeDecoration(
            color: WColors.white,
            shape: CircleBorder(),
          ),
          child: Icon(
            Icons.chevron_left,
            color: WColors.textPrimary,
            size: 20.sp,
          ),
        ),
        onPressed: onPressed ?? () => context.pop(),
      ),
    );
  }
}
