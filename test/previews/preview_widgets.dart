import 'package:app_starter/shared/styles/color.dart';
import 'package:flutter/material.dart';

/// Stacks labelled variants vertically so one entry can show every state.
class PreviewColumn extends StatelessWidget {
  const PreviewColumn({super.key, required this.items, this.spacing = 20});

  /// Label -> widget, in display order.
  final List<(String, Widget)> items;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (label, child) in items) ...[
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: WColors.slate500,
              ),
            ),
            const SizedBox(height: 6),
            child,
            SizedBox(height: spacing),
          ],
        ],
      ),
    );
  }
}
