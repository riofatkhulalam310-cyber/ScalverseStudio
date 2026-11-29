import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';

/// ScaleVerse Studio official Kaiju mark + editorial wordmark.
class ScaleverseWordmark extends StatelessWidget {
  final bool compact;
  final Color? color;
  const ScaleverseWordmark({super.key, this.compact = false, this.color});

  @override
  Widget build(BuildContext context) {
    final foreground = color ?? AppColors.textPrimary;
    final logoSize = compact ? 32.0 : 40.0;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: logoSize,
          height: logoSize,
          child: Image.asset(
            'assets/images/scaleverse_logo_mark.png',
            fit: BoxFit.contain,
            color: foreground,
            errorBuilder: (_, _, _) => Container(
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.primaryAccent, width: 1.5),
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Icon(
                Icons.change_history_rounded,
                color: AppColors.primaryAccent,
                size: 20,
              ),
            ),
          ),
        ),
        const SizedBox(width: 9),
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'SCALEVERSE',
              style: TextStyle(
                color: foreground,
                fontWeight: FontWeight.w800,
                fontSize: compact ? 13 : 16,
                letterSpacing: 0.9,
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: compact ? 8 : 12,
                  height: 1.2,
                  color: AppColors.primaryAccent,
                ),
                const SizedBox(width: 4),
                Text(
                  'STUDIO',
                  style: TextStyle(
                    color: AppColors.primaryAccent,
                    fontWeight: FontWeight.w700,
                    fontSize: compact ? 7 : 8,
                    letterSpacing: compact ? 2.6 : 3.4,
                  ),
                ),
                const SizedBox(width: 4),
                Container(
                  width: compact ? 8 : 12,
                  height: 1.2,
                  color: AppColors.primaryAccent,
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}
