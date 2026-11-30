import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:app_starter/shared/styles/color.dart';

class WBackButton extends StatelessWidget {
  const WBackButton({super.key});

  @override
  Widget build(BuildContext context) {
    final size = 32.sp;

    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: () => context.pop(),
        borderRadius: BorderRadius.circular(50),
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(50),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.black.withValues(alpha: 0.45),
                Colors.black.withValues(alpha: 0.35),
              ],
            ),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.15),
              width: 0.5,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.25),
                offset: const Offset(0, 4),
                blurRadius: 12,
                spreadRadius: 0,
              ),
            ],
          ),
          child: Icon(
            Icons.chevron_left_rounded,
            color: WColors.white,
            size: 18.sp,
          ),
        ),
      ),
    );
  }
}
