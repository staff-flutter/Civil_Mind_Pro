import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Mirrors "Step 1 … Step 6" in the BOQ generation user-flow diagram:
/// Categories -> Dimensions -> Generate -> Review -> Approve -> Export.
class FlowStepper extends StatelessWidget {
  static const steps = [
    'Categories',
    'Dimensions',
    'Generate',
    'Review',
    'Approve',
    'Export',
  ];

  final int currentIndex; // 0-based

  const FlowStepper({super.key, required this.currentIndex});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: steps.length,
        separatorBuilder: (_, __) => const SizedBox(width: 6),
        itemBuilder: (context, i) {
          final isDone = i < currentIndex;
          final isCurrent = i == currentIndex;
          final Color fg = isCurrent
              ? Colors.white
              : isDone
              ? AppColors.teal
              : AppColors.inkFaint;
          final Color bg = isCurrent
              ? AppColors.teal
              : isDone
              ? AppColors.tealSoft
              : Colors.transparent;
          final Color border = isCurrent || isDone
              ? Colors.transparent
              : AppColors.line;

          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${i + 1}',
                  style: TextStyle(
                    color: fg,
                    fontFamily: 'monospace',
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  steps[i],
                  style: TextStyle(
                    color: fg,
                    fontSize: 12.5,
                    fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
