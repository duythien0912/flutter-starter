import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:app_starter/l10n/app_localizations.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../styles/color.dart';
import '../styles/text_style.dart';

class ConnectivityBanner extends StatefulWidget {
  const ConnectivityBanner({required this.child, super.key});

  final Widget child;

  @override
  State<ConnectivityBanner> createState() => _ConnectivityBannerState();
}

class _ConnectivityBannerState extends State<ConnectivityBanner>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _controller;
  late final Animation<double> _heightFactor;
  late final ValueNotifier<bool> _isOffline;

  late final StreamSubscription<List<ConnectivityResult>> _sub;
  Timer? _hideTimer;

  @override
  void initState() {
    super.initState();

    _isOffline = ValueNotifier(false);

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    );
    _heightFactor = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOut,
      reverseCurve: Curves.easeIn,
    );

    _sub = Connectivity().onConnectivityChanged.listen(_onConnectivityChanged);

    WidgetsBinding.instance.addObserver(this);

    Connectivity().checkConnectivity().then((results) {
      if (!mounted) return;
      final offline = results.contains(ConnectivityResult.none);
      if (offline) {
        _isOffline.value = true;
        _controller.value = 1.0;
      }
    });
  }

  void _onConnectivityChanged(List<ConnectivityResult> results) {
    if (!mounted) return;
    final offline = results.contains(ConnectivityResult.none);

    if (offline && !_isOffline.value) {
      _hideTimer?.cancel();
      _isOffline.value = true;
      _controller.forward();
    } else if (!offline && _isOffline.value) {
      _isOffline.value = false;
      _hideTimer = Timer(const Duration(seconds: 2), () {
        if (!mounted) return;
        _controller.reverse();
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _recheckConnectivity();
    }
  }

  void _recheckConnectivity() {
    Connectivity().checkConnectivity().then((results) {
      if (!mounted) return;
      _onConnectivityChanged(results);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _hideTimer?.cancel();
    _sub.cancel();
    _controller.dispose();
    _isOffline.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      child: Stack(
        children: [
          Positioned.fill(
            child: Column(
              children: [
                SizeTransition(
                  sizeFactor: _heightFactor,
                  alignment: Alignment.topCenter,
                  child: SizedBox(height: 28.sp),
                ),
                Expanded(child: widget.child),
              ],
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: ValueListenableBuilder<bool>(
              valueListenable: _isOffline,
              builder: (context, isOffline, _) =>
                  AnnotatedRegion<SystemUiOverlayStyle>(
                value: isOffline
                    ? SystemUiOverlayStyle.light
                    : SystemUiOverlayStyle.dark,
                child: SizeTransition(
                  sizeFactor: _heightFactor,
                  alignment: Alignment.topCenter,
                  child: _Banner(isOffline: isOffline),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({
    required this.isOffline,
  });

  final bool isOffline;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isOnline = !isOffline;

    final bgColor = isOnline ? const Color(0xFF16A34A) : WColors.black;
    final Widget icon = isOnline
        ? Icon(Icons.wifi_rounded, color: WColors.white, size: 14.sp)
        : SvgPicture.asset(
            'assets/icons/link_slash.svg',
            width: 14.sp,
            height: 14.sp,
          );
    final label = isOnline
        ? (l10n?.connectivityBackOnline ?? 'Back online')
        : (l10n?.connectivityOffline ?? 'No network connection.');

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: double.infinity,
      color: bgColor,
      padding: EdgeInsets.symmetric(vertical: 8.sp, horizontal: 16.sp)
          .copyWith(top: 2.sp),
      child: SafeArea(
        bottom: false,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            icon,
            SizedBox(width: 6.sp),
            Text(
              label,
              style: WTextStyle.bodySmall.copyWith(
                color: WColors.white,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
