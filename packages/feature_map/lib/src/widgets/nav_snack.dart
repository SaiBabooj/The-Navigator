import 'package:core_ui/core_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Styled feedback banner matching the parchment palette.
void showNavSnack(BuildContext context, String message, {bool error = false}) {
  final messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      content: Row(
        children: [
          Icon(
            error ? Icons.error_outline : Icons.check_circle_outline,
            size: 19,
            color: error ? NavColors.parchmentLight : NavColors.ochre,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: NavTypography.bodyMedium.copyWith(
                color: NavColors.parchmentLight,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
      backgroundColor: error ? NavColors.rust : NavColors.sepiaInk,
      behavior: SnackBarBehavior.floating,
      duration: const Duration(seconds: 3),
      elevation: 6,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: NavColors.parchmentLight.withValues(alpha: 0.22),
          width: 1,
        ),
      ),
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 14),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    ),
  );
}
