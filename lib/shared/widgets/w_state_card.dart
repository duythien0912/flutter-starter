import 'package:flutter/material.dart';
import 'package:app_starter/shared/styles/color.dart';
import 'package:app_starter/shared/styles/figma_scale.dart';

class WStateCard extends StatelessWidget {
  const WStateCard({super.key, required this.child, this.padding});

  final Widget child;

  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding:
          padding ?? EdgeInsets.symmetric(horizontal: 20.fw, vertical: 24.fw),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: WColors.white, width: 2.fw)),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [WColors.orange05, WColors.white],
        ),
        borderRadius: BorderRadius.circular(24.fr),
      ),
      child: child,
    );
  }
}
