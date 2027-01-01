import 'dart:async';
import 'dart:math' as math;

import 'package:core_ui/core_ui.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import 'qr_links.dart';

/// Full-screen camera scanner for ride QRs. Reports the normalised
/// 6-character room code through [onDetected]; the caller is expected to pop
/// the route.
class QrScannerPage extends StatefulWidget {
  const QrScannerPage({super.key, required this.onDetected});

  final ValueChanged<String> onDetected;

  @override
  State<QrScannerPage> createState() => _QrScannerPageState();
}

class _QrScannerPageState extends State<QrScannerPage> {
  final MobileScannerController _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
    formats: const [BarcodeFormat.qrCode],
  );
  bool _handled = false;
  String? _invalidMessage;
  Timer? _invalidTimer;

  @override
  void dispose() {
    _invalidTimer?.cancel();
    unawaited(_controller.dispose());
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_handled) return;
    for (final barcode in capture.barcodes) {
      final raw = barcode.rawValue;
      if (raw == null) continue;
      final code = parseRideCode(raw);
      if (code != null) {
        _handled = true;
        unawaited(HapticFeedback.mediumImpact());
        widget.onDetected(code);
        return;
      }
      _showInvalid();
      return;
    }
  }

  void _showInvalid() {
    _invalidTimer?.cancel();
    if (mounted) {
      setState(() => _invalidMessage = 'That QR isn’t a Navigator ride invite');
    }
    _invalidTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _invalidMessage = null);
    });
  }

  Future<void> _retry() async {
    try {
      await _controller.start();
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: NavColors.leather,
      body: Stack(
        fit: StackFit.expand,
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: _onDetect,
            fit: BoxFit.cover,
            errorBuilder: (context, error) =>
                _ScannerErrorView(error: error, onRetry: _retry),
            placeholderBuilder: (context) => const ColoredBox(
              color: NavColors.leather,
              child: Center(
                child: CircularProgressIndicator(color: NavColors.ochre),
              ),
            ),
          ),
          const IgnorePointer(
            child: CustomPaint(painter: _ScanFramePainter()),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 560),
                    child: Row(
                      children: [
                        PressableIcon(
                          icon: Icons.arrow_back,
                          tooltip: 'Back',
                          color: NavColors.parchmentLight,
                          background: NavColors.leather.withValues(alpha: 0.72),
                          onPressed: () => Navigator.of(context).maybePop(),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'SCAN RIDE QR',
                                style: NavTypography.labelLarge.copyWith(
                                  color: NavColors.parchmentLight,
                                  letterSpacing: 1.6,
                                ),
                              ),
                              Text(
                                'POINT AT THE HOST’S RIDE QR',
                                style: NavTypography.accentLabel.copyWith(
                                  fontSize: 9.5,
                                  color: NavColors.ochre,
                                ),
                              ),
                            ],
                          ),
                        ),
                        ValueListenableBuilder<MobileScannerState>(
                          valueListenable: _controller,
                          builder: (context, state, _) {
                            final torchOn = state.torchState == TorchState.on;
                            final available =
                                state.torchState != TorchState.unavailable;
                            return PressableIcon(
                              icon: torchOn ? Icons.flash_on : Icons.flash_off,
                              tooltip:
                                  torchOn ? 'Turn torch off' : 'Turn torch on',
                              color: torchOn
                                  ? NavColors.ochre
                                  : NavColors.parchmentLight,
                              background:
                                  NavColors.leather.withValues(alpha: 0.72),
                              onPressed: available
                                  ? () => unawaited(_controller.toggleTorch())
                                  : null,
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: 20,
            right: 20,
            bottom: 0,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 18),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_invalidMessage != null) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: NavColors.rust,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x66000000),
                              offset: Offset(0, 4),
                              blurRadius: 12,
                              spreadRadius: -3,
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.error_outline,
                              size: 18,
                              color: NavColors.parchmentLight,
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                _invalidMessage!,
                                style: NavTypography.bodySmall.copyWith(
                                  color: NavColors.parchmentLight,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: NavColors.leather.withValues(alpha: 0.72),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: NavColors.ochre.withValues(alpha: 0.5),
                          width: 1,
                        ),
                      ),
                      child: Text(
                        'The room code is picked up automatically',
                        textAlign: TextAlign.center,
                        style: NavTypography.bodySmall.copyWith(
                          color: NavColors.parchmentLight,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ScanFramePainter extends CustomPainter {
  const _ScanFramePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final side = math.min(size.width * 0.68, 280.0);
    final rect = Rect.fromCenter(
      center: Offset(size.width / 2, size.height * 0.46),
      width: side,
      height: side,
    );
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(24));

    final shade = Path.combine(
      PathOperation.difference,
      Path()..addRect(Offset.zero & size),
      Path()..addRRect(rrect),
    );
    canvas.drawPath(shade, Paint()..color = const Color(0x8C000000));

    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = NavColors.parchmentLight.withValues(alpha: 0.85),
    );

    final cornerPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.5
      ..strokeCap = StrokeCap.round
      ..color = NavColors.rust;
    const len = 26.0;
    const r = 24.0;
    void corner(Offset origin, double dx, double dy) {
      canvas.drawLine(origin, origin + Offset(dx * len, 0), cornerPaint);
      canvas.drawLine(origin, origin + Offset(0, dy * len), cornerPaint);
    }

    corner(Offset(rect.left - 3, rect.top + r - 4), 1, 1);
    corner(Offset(rect.right + 3, rect.top + r - 4), -1, 1);
    corner(Offset(rect.left - 3, rect.bottom - r + 4), 1, -1);
    corner(Offset(rect.right + 3, rect.bottom - r + 4), -1, -1);
  }

  @override
  bool shouldRepaint(covariant _ScanFramePainter oldDelegate) => false;
}

class _ScannerErrorView extends StatelessWidget {
  const _ScannerErrorView({required this.error, required this.onRetry});

  final MobileScannerException error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final permission =
        error.errorCode == MobileScannerErrorCode.permissionDenied;
    final title = permission ? 'CAMERA ACCESS NEEDED' : 'CAMERA UNAVAILABLE';
    final message = permission
        ? 'Allow camera access for The Navigator in settings, then come back to scan the ride QR.'
        : 'The camera could not start on this device. You can still enter the room code by hand.';

    return ColoredBox(
      color: NavColors.leather,
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(26),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 84,
                    height: 84,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: NavColors.parchmentLight.withValues(alpha: 0.08),
                      border: Border.all(
                        color: NavColors.ochre.withValues(alpha: 0.6),
                        width: 1.3,
                      ),
                    ),
                    child: Icon(
                      permission
                          ? Icons.no_photography_outlined
                          : Icons.videocam_off_outlined,
                      size: 38,
                      color: NavColors.ochre,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: NavTypography.accentTitle.copyWith(
                      color: NavColors.parchmentLight,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: NavTypography.bodyMedium.copyWith(
                      color: NavColors.parchment,
                    ),
                  ),
                  const SizedBox(height: 20),
                  NavButton(
                    label: 'Try again',
                    icon: Icons.refresh,
                    variant: NavButtonVariant.outlined,
                    onPressed: onRetry,
                  ),
                  const SizedBox(height: 10),
                  NavButton(
                    label: 'Enter code instead',
                    icon: Icons.keyboard_alt_outlined,
                    variant: NavButtonVariant.ghost,
                    onPressed: () => Navigator.of(context).maybePop(),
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
