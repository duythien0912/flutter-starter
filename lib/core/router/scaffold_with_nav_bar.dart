import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:app_starter/shared/styles/color.dart';
import 'package:app_starter/shared/widgets/w_floating_nav_bar.dart';
import 'package:app_starter/shared/widgets/w_gradient_blur.dart';

class ScaffoldWithNavBar extends StatelessWidget {
  const ScaffoldWithNavBar({required this.child, super.key});

  final StatefulNavigationShell child;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Scaffold(
        body: Stack(
          children: [
            Positioned.fill(child: child),
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  const Positioned.fill(
                    child: WGradientBlur(
                      maxBlur: 8,
                      strongestAtBottom: true,
                    ),
                  ),
                  Positioned.fill(
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              WColors.orange10.withValues(alpha: 0),
                              WColors.orange10,
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  WFloatingNavBar(
                    selectedIndex: child.currentIndex,
                    onTabSelected: _selectTab,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _selectTab(int index) {
    child.goBranch(index, initialLocation: true);
  }
}
