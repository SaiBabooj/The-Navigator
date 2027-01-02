import 'package:core_ui/core_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'update_service.dart';

/// Asks the rider whether to install [info]. `true` = update, `false` = later,
/// `null` = dismissed without a choice.
Future<bool?> showUpdateDialog(BuildContext context, {required UpdateInfo info}) {
  final notes = info.notes.trim();
  return showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      backgroundColor: NavColors.parchmentLight,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: NavColors.sepiaInk, width: 1.3),
      ),
      title: const Text(
        'NEW CHARTS AVAILABLE',
        style: NavTypography.displaySmall,
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Version ${info.versionName} is ready for the open road.',
            style: NavTypography.bodyMedium,
          ),
          if (notes.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              notes,
              style: NavTypography.bodySmall.copyWith(
                color: NavColors.sepiaInkSoft,
              ),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () {
            playNavCue(dialogContext, NavCue.tap);
            Navigator.of(dialogContext).pop(false);
          },
          child: Text(
            'LATER',
            style: NavTypography.caption.copyWith(
              color: NavColors.sepiaInkSoft,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
            ),
          ),
        ),
        TextButton(
          onPressed: () {
            playNavCue(dialogContext, NavCue.tap);
            Navigator.of(dialogContext).pop(true);
          },
          child: Text(
            'UPDATE',
            style: NavTypography.caption.copyWith(
              color: NavColors.spiceDeep,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
            ),
          ),
        ),
      ],
    ),
  );
}
