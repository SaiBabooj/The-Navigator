import 'package:core_ui/core_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Styled feedback banner matching the parchment palette.
void showNavSnack(BuildContext context, String message, {bool error = false}) {
  final messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      content: Text(
        message,
        style: NavTypography.bodyMedium.copyWith(color: NavColors.parchmentLight),
      ),
      backgroundColor: error ? NavColors.rust : NavColors.sepiaInk,
      behavior: SnackBarBehavior.floating,
      duration: const Duration(seconds: 3),
    ),
  );
}
