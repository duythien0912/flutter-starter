import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:app_starter/l10n/app_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:app_starter/shared/styles/color.dart';
import 'package:app_starter/shared/styles/figma_scale.dart';
import 'package:app_starter/shared/styles/text_style.dart';

class WSheet extends StatelessWidget {
  const WSheet({
    super.key,
    required this.title,
    required this.child,
    this.scrollable = true,
    this.titleWidget,
    this.onBack,
  });

  final String title;

  final VoidCallback? onBack;

  final Widget? titleWidget;

  final Widget child;

  final bool scrollable;

  static double get _gap3 => 10.5.w;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final bottomInset = media.viewInsets.bottom > 0
        ? media.viewInsets.bottom
        : media.padding.bottom;

    return Align(
      alignment: Alignment.bottomCenter,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          _gap3,
          0,
          _gap3,
          _gap3 + bottomInset,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: media.size.height - 104.7.h - media.viewInsets.bottom,
          ),
          child: WSheetCard(
            title: title,
            titleWidget: titleWidget,
            scrollable: scrollable,
            onBack: onBack,
            child: child,
          ),
        ),
      ),
    );
  }
}

class WSheetCard extends StatelessWidget {
  const WSheetCard({
    super.key,
    required this.title,
    required this.child,
    this.scrollable = true,
    this.titleWidget,
    this.onBack,
  });

  final String title;
  final Widget child;
  final bool scrollable;

  final Widget? titleWidget;

  final VoidCallback? onBack;

  static double get _gap4 => 14.0.w;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: WColors.white,
      borderRadius: BorderRadius.circular(20.9.r),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildHead(context),
          Flexible(child: _buildBody()),
        ],
      ),
    );
  }

  Widget _buildHead(BuildContext context) {
    final back = onBack;
    return Padding(
      padding: EdgeInsets.fromLTRB(_gap4, 14.0.h, _gap4, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (back != null) ...[
            WSheetBackButton(onPressed: back),
            SizedBox(width: _gap4),
          ],
          Expanded(child: titleWidget ?? WSheetTitle(title)),
          if (back == null) ...[
            SizedBox(width: _gap4),
            const WSheetCloseButton(),
          ],
        ],
      ),
    );
  }

  Widget _buildBody() {
    final padded = Padding(
      padding: EdgeInsets.fromLTRB(_gap4, 10.5.h, _gap4, 14.0.h),
      child: child,
    );
    return scrollable ? SingleChildScrollView(child: padded) : padded;
  }
}

class WSheetTitle extends StatelessWidget {
  const WSheetTitle(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) {
    if (title.isEmpty) return SizedBox(height: 32.fw);
    return Text(
      title,
      style: WTextStyle.titleXl.figma,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
    );
  }
}

class WSheetCloseButton extends StatelessWidget {
  const WSheetCloseButton({super.key, this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: AppLocalizations.of(context)!.commonClose,
      child: InkWell(
        key: const ValueKey('w-sheet-close'),
        onTap: () {
          WSheetDismissal.mark(context, WSheetCloseMethods.closeButton);
          (onPressed ?? () => Navigator.of(context).maybePop())();
        },
        customBorder: const CircleBorder(),
        child: Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: WColors.white,
            shape: BoxShape.circle,
            border: Border.all(color: WColors.neutral30, width: 2),
          ),
          alignment: Alignment.center,
          child: const Icon(Icons.close, size: 16, color: WColors.black),
        ),
      ),
    );
  }
}

class WSheetBackButton extends StatelessWidget {
  const WSheetBackButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: AppLocalizations.of(context)!.commonBack,
      child: InkWell(
        key: const ValueKey('w-sheet-back'),
        onTap: () {
          WSheetDismissal.mark(context, WSheetCloseMethods.closeButton);
          onPressed();
        },
        customBorder: const CircleBorder(),
        child: Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: WColors.white,
            shape: BoxShape.circle,
            border: Border.all(color: WColors.neutral30, width: 2),
          ),
          padding: const EdgeInsets.fromLTRB(
            8 + 16 * .25,
            8 + 16 * .1111,
            8 + 16 * .3194,
            8 + 16 * .111,
          ),
          child: SvgPicture.asset(
            'assets/icons/chevron_left.svg',
            fit: BoxFit.fill,
            colorFilter:
                const ColorFilter.mode(WColors.objectPrimary, BlendMode.srcIn),
          ),
        ),
      ),
    );
  }
}

abstract class WSheetCloseMethods {
  static const closeButton = 'close-button';
  static const outsideTap = 'outside-tap';
  static const backGesture = 'back-gesture';
}

class WSheetDismissal {
  String? method;

  static void mark(BuildContext context, String method) {
    final scope =
        context.getInheritedWidgetOfExactType<_WSheetDismissalScope>();
    scope?.dismissal.method = method;
  }
}

class _WSheetDismissalScope extends InheritedWidget {
  const _WSheetDismissalScope({required this.dismissal, required super.child});

  final WSheetDismissal dismissal;

  @override
  bool updateShouldNotify(_WSheetDismissalScope oldWidget) => false;
}

class WSheetDismissFrame extends StatelessWidget {
  const WSheetDismissFrame({
    super.key,
    required this.dismissal,
    required this.isDismissible,
    required this.child,
  });

  final WSheetDismissal dismissal;
  final bool isDismissible;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    Widget frame = _WSheetDismissalScope(
      dismissal: dismissal,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (isDismissible)
            Positioned.fill(
              child: GestureDetector(
                key: const ValueKey('w-sheet-outside'),
                behavior: HitTestBehavior.opaque,
                excludeFromSemantics: true,
                onTap: () {
                  dismissal.method = WSheetCloseMethods.outsideTap;
                  Navigator.of(context).maybePop();
                },
              ),
            ),
          child,
        ],
      ),
    );
    if (Router.maybeOf(context)?.backButtonDispatcher != null) {
      frame = BackButtonListener(
        onBackButtonPressed: () async {
          dismissal.method = WSheetCloseMethods.backGesture;
          return false; // Not handled: the router still pops the sheet.
        },
        child: frame,
      );
    }
    return frame;
  }
}

void reportWSheetClose<T>(
  Future<T?> closed,
  WSheetDismissal dismissal, {
  void Function(String closeMethod)? onClosed,
}) {
  unawaited(closed.then((result) {
    final method = dismissal.method;
    if (result != null || method == null) return;
    onClosed?.call(method);
  }));
}

Future<T?> showWSheet<T>({
  required BuildContext context,
  required String title,
  required Widget child,
  bool scrollable = true,
  bool isDismissible = true,
  Widget? titleWidget,
  VoidCallback? onBack,
  void Function(String closeMethod)? onClosed,
}) {
  final dismissal = WSheetDismissal();
  final routerNavigator =
      GoRouter.maybeOf(context)?.routerDelegate.navigatorKey.currentContext;
  final closed = showGeneralDialog<T>(
    context: routerNavigator ?? context,
    useRootNavigator: routerNavigator == null,
    barrierDismissible: isDismissible,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: Colors.transparent,
    transitionDuration: const Duration(milliseconds: 280),
    pageBuilder: (_, __, ___) => WSheetDismissFrame(
      dismissal: dismissal,
      isDismissible: isDismissible,
      child: WSheet(
        title: title,
        titleWidget: titleWidget,
        scrollable: scrollable,
        onBack: onBack,
        child: child,
      ),
    ),
    transitionBuilder: (context, animation, _, sheet) {
      if (MediaQuery.disableAnimationsOf(context)) return sheet;
      final dimAndBlur = FadeTransition(
        opacity: CurvedAnimation(
          parent: animation,
          curve: const Interval(0, 220 / 280, curve: Curves.ease),
        ),
        child: IgnorePointer(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
            child: Container(
              color: WColors.black.withValues(alpha: 0.1),
            ),
          ),
        ),
      );
      final slide = SlideTransition(
        position: Tween<Offset>(begin: const Offset(0, 1), end: Offset.zero)
            .animate(CurvedAnimation(
          parent: animation,
          curve: const Cubic(0.32, 0.72, 0, 1),
        )),
        child: FadeTransition(
          opacity: CurvedAnimation(
            parent: animation,
            curve: const Interval(0, 220 / 280, curve: Curves.ease),
          ),
          child: sheet,
        ),
      );
      final sheetLayer = isDismissible
          ? GestureDetector(
              behavior: HitTestBehavior.deferToChild,
              onVerticalDragEnd: (details) {
                if ((details.primaryVelocity ?? 0) > 300) {
                  dismissal.method = WSheetCloseMethods.backGesture;
                  Navigator.of(context).maybePop();
                }
              },
              child: slide,
            )
          : slide;
      return Stack(
        children: [dimAndBlur, sheetLayer],
      );
    },
  );
  reportWSheetClose(
    closed,
    dismissal,
    onClosed: onClosed,
  );
  return closed;
}
