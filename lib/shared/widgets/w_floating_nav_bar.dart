import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:app_starter/l10n/app_localizations.dart';
import 'package:app_starter/shared/styles/color.dart';
import 'package:app_starter/shared/styles/text_style.dart';

abstract final class NavBarKeys {
  static const home = 'nav-home';
  static const profile = 'nav-profile';
}

class WFloatingNavBar extends StatelessWidget {
  const WFloatingNavBar({
    required this.selectedIndex,
    required this.onTabSelected,
    super.key,
  });

  final int? selectedIndex;
  final ValueChanged<int> onTabSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return SafeArea(
      top: false,
      left: false,
      right: false,
      minimum: EdgeInsets.only(bottom: 12.sp),
      child: Padding(
        padding: EdgeInsets.fromLTRB(12.sp, 10.sp, 12.sp, 0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 164.sp,
              height: 64.sp,
              padding: EdgeInsets.all(4.sp),
              decoration: BoxDecoration(
                color: WColors.white,
                borderRadius: BorderRadius.circular(32.r),
                boxShadow: [
                  BoxShadow(
                    color: WColors.black.withValues(alpha: 0.08),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  _tab(0, l10n.navHome, 'tab_home.svg', NavBarKeys.home),
                  SizedBox(width: 4.sp),
                  _tab(1, l10n.navProfile, 'tab_profile.svg',
                      NavBarKeys.profile),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tab(
    int index,
    String label,
    String asset,
    String identifier,
  ) {
    final selected = selectedIndex == index;
    return Expanded(
      child: Semantics(
        container: true,
        identifier: identifier,
        button: true,
        selected: selected,
        label: label,
        child: InkWell(
          onTap: () => onTabSelected(index),
          borderRadius: BorderRadius.circular(24.r),
          child: Container(
            decoration: BoxDecoration(
              color: selected
                  ? WColors.orange05.withValues(alpha: 0.6)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(24.r),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: 24.sp,
                  height: 24.sp,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 180),
                    child: selected
                        ? SvgPicture.asset(
                            'assets/icons/$asset',
                            width: 24.sp,
                            height: 24.sp,
                            colorFilter: const ColorFilter.mode(
                              WColors.primary,
                              BlendMode.srcIn,
                            ),
                          )
                        : SvgPicture.asset(
                            'assets/icons/$asset',
                            width: 24.sp,
                            height: 24.sp,
                            colorFilter: ColorFilter.mode(
                              WColors.neutral50,
                              BlendMode.srcIn,
                            ),
                          ),
                  ),
                ),
                SizedBox(height: 2.sp),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: WTextStyle.bodySmall.copyWith(
                    fontSize: 11.sp,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                    color: selected ? WColors.primary : WColors.neutral50,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
