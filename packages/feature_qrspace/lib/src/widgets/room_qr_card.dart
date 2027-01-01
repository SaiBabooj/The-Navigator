import 'package:core_ui/core_ui.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../qr_links.dart';

/// Parchment sheet with a scannable ride-invite QR, the room code and copy
/// actions. Shown by the host from the live ride HUD.
class RoomQrCard extends StatelessWidget {
  const RoomQrCard({super.key, required this.code, this.roomName});

  final String code;
  final String? roomName;

  String get _normalizedCode => code.trim().toUpperCase();

  Future<void> _copy(BuildContext context, String text, String message) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!context.mounted) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            message,
            style: NavTypography.bodyMedium.copyWith(
              color: NavColors.parchmentLight,
            ),
          ),
          backgroundColor: NavColors.sepiaInk,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          duration: const Duration(seconds: 2),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final title = roomName?.trim().isNotEmpty == true
        ? roomName!.trim().toUpperCase()
        : 'RIDE ROOM';
    final link = roomJoinLink(_normalizedCode);

    return Center(
      widthFactor: 1,
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Container(
          decoration: const BoxDecoration(
            borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
            border: Border(
              top: BorderSide(color: NavColors.sepiaInk, width: 1.6),
              left: BorderSide(color: NavColors.sepiaInk, width: 1.2),
              right: BorderSide(color: NavColors.sepiaInk, width: 1.2),
            ),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [NavColors.parchmentLight, NavColors.parchment],
            ),
            boxShadow: [
              BoxShadow(
                color: Color(0x404A3620),
                offset: Offset(0, -4),
                blurRadius: 20,
                spreadRadius: -6,
              ),
            ],
          ),
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 44,
                      height: 4,
                      decoration: BoxDecoration(
                        color: NavColors.sepiaInkSoft.withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: NavColors.rust.withValues(alpha: 0.12),
                          border: Border.all(
                            color: NavColors.inkLineStrong,
                            width: 1,
                          ),
                        ),
                        child: const Icon(
                          Icons.qr_code_2,
                          size: 20,
                          color: NavColors.rust,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'SCAN TO JOIN',
                              style: NavTypography.accentLabel.copyWith(
                                fontSize: 10,
                                letterSpacing: 2.2,
                              ),
                            ),
                            Text(
                              title,
                              style: NavTypography.labelLarge,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      PressableIcon(
                        icon: Icons.close,
                        tooltip: 'Close',
                        onPressed: () => Navigator.of(context).maybePop(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Center(
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: NavColors.parchmentLight,
                        borderRadius: BorderRadius.circular(20),
                        border:
                            Border.all(color: NavColors.sepiaInk, width: 1.4),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x2E4A3620),
                            offset: Offset(0, 4),
                            blurRadius: 12,
                            spreadRadius: -4,
                          ),
                        ],
                      ),
                      child: QrImageView(
                        data: link,
                        size: 212,
                        padding: EdgeInsets.zero,
                        backgroundColor: Colors.transparent,
                        errorCorrectionLevel: QrErrorCorrectLevel.M,
                        eyeStyle: const QrEyeStyle(
                          eyeShape: QrEyeShape.square,
                          color: NavColors.sepiaInk,
                        ),
                        dataModuleStyle: const QrDataModuleStyle(
                          dataModuleShape: QrDataModuleShape.square,
                          color: NavColors.sepiaInk,
                        ),
                        semanticsLabel:
                            'Ride join QR for room $_normalizedCode',
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    _normalizedCode,
                    textAlign: TextAlign.center,
                    style: NavTypography.displaySmall.copyWith(
                      fontSize: 30,
                      letterSpacing: 10,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    link,
                    textAlign: TextAlign.center,
                    style: NavTypography.caption,
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: NavButton(
                          label: 'Copy invite link',
                          icon: Icons.link,
                          onPressed: () => _copy(
                            context,
                            link,
                            'Invite link copied',
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: NavButton(
                          label: 'Copy code',
                          icon: Icons.copy_rounded,
                          variant: NavButtonVariant.outlined,
                          onPressed: () => _copy(
                            context,
                            _normalizedCode,
                            'Room code $_normalizedCode copied',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Riders scan this in The Navigator → QR Space',
                    textAlign: TextAlign.center,
                    style: NavTypography.caption,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
