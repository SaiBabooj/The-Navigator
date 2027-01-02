import 'package:core_ui/core_ui.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'qr_links.dart';
import 'qr_scanner_page.dart';

typedef QrScannerBuilder = Widget Function(
  BuildContext context, {
  required ValueChanged<String> onDetected,
});

/// QR Space: scan the host's ride QR or type the 6-character room code to
/// join a ride. Both paths hand the normalised code to [onJoinCode], which
/// the app routes to the join screen (the same landing as deep links).
class QrSpacePage extends StatefulWidget {
  const QrSpacePage({super.key, this.onJoinCode, this.scannerBuilder});

  final ValueChanged<String>? onJoinCode;

  /// Overrides the camera scanner; widget tests cannot host the native view.
  final QrScannerBuilder? scannerBuilder;

  @override
  State<QrSpacePage> createState() => _QrSpacePageState();
}

class _QrSpacePageState extends State<QrSpacePage> {
  final _codeController = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  void _clearError() {
    if (_error != null) setState(() => _error = null);
  }

  void _submit(String raw) {
    FocusScope.of(context).unfocus();
    final code = parseRideCode(raw);
    if (code == null) {
      setState(() => _error = 'Enter the 6-character room code');
      return;
    }
    if (_error != null) setState(() => _error = null);
    widget.onJoinCode?.call(code);
  }

  Future<void> _openScanner() async {
    _clearError();
    final builder = widget.scannerBuilder ??
        (BuildContext context, {required ValueChanged<String> onDetected}) =>
            QrScannerPage(onDetected: onDetected);
    // Root navigator so the camera view covers the shell's bottom tabs.
    final code = await Navigator.of(context, rootNavigator: true).push<String>(
      MaterialPageRoute(
        builder: (routeContext) => builder(
          routeContext,
          onDetected: (code) => Navigator.of(routeContext).pop(code),
        ),
      ),
    );
    if (!mounted || code == null) return;
    _submit(code);
  }

  @override
  Widget build(BuildContext context) {
    return ParchmentScaffold(
      title: 'QR Space',
      subtitle: 'Join a ride in one scan',
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FadeSlideIn(
                    child: Column(
                      children: [
                        Container(
                          width: 92,
                          height: 92,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              colors: [
                                NavColors.parchmentLight,
                                NavColors.parchment.withValues(alpha: 0.4),
                              ],
                            ),
                            border: Border.all(
                              color: NavColors.sepiaInkSoft,
                              width: 1.4,
                            ),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x334A3620),
                                offset: Offset(0, 6),
                                blurRadius: 16,
                                spreadRadius: -4,
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.qr_code_2,
                            size: 62,
                            color: NavColors.sepiaInk,
                          ),
                        ),
                        const SizedBox(height: 12),
                        const NavBadge(
                          label: 'Phase 3 · Scan, share, ride',
                          color: NavColors.ochreDeep,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  if (_error != null) ...[
                    FadeSlideIn(
                      child: _ErrorBanner(message: _error!),
                    ),
                    const SizedBox(height: 12),
                  ],
                  FadeSlideIn(
                    delay: const Duration(milliseconds: 60),
                    child: _QrCard(
                      icon: Icons.qr_code_scanner,
                      title: 'Scan a ride QR',
                      subtitle: 'Point the camera at the host’s QR',
                      children: [
                        NavButton(
                          label: 'Open scanner',
                          icon: Icons.qr_code_scanner,
                          onPressed: _openScanner,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  FadeSlideIn(
                    delay: const Duration(milliseconds: 120),
                    child: _QrCard(
                      icon: Icons.keyboard_alt_outlined,
                      title: 'Enter a room code',
                      subtitle: 'Type the 6 characters the host shared',
                      children: [
                        TextField(
                          controller: _codeController,
                          maxLength: 6,
                          textAlign: TextAlign.center,
                          textCapitalization: TextCapitalization.characters,
                          autocorrect: false,
                          enableSuggestions: false,
                          style: NavTypography.displaySmall.copyWith(
                            letterSpacing: 8,
                            fontSize: 26,
                          ),
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                              RegExp('[A-Za-z0-9]'),
                            ),
                            _UpperCaseFormatter(),
                          ],
                          decoration: _fieldDecoration(
                            label: 'Room code',
                            hint: 'ABC123',
                          ),
                          onSubmitted: (_) => _submit(_codeController.text),
                          onChanged: (_) => _clearError(),
                        ),
                        const SizedBox(height: 10),
                        NavButton(
                          label: 'Join ride',
                          icon: Icons.login,
                          variant: NavButtonVariant.outlined,
                          onPressed: () => _submit(_codeController.text),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  const FadeSlideIn(
                    delay: Duration(milliseconds: 180),
                    child: _QrCard(
                      icon: Icons.explore_outlined,
                      title: 'How invites travel',
                      subtitle: 'Every path lands on the same join screen',
                      children: [
                        _HowRow(
                          icon: Icons.qr_code_2,
                          label: 'Hosts show a ride QR right from the live map',
                        ),
                        SizedBox(height: 8),
                        _HowRow(
                          icon: Icons.link,
                          label:
                              'Invite links open the app straight to the room',
                        ),
                        SizedBox(height: 8),
                        _HowRow(
                          icon: Icons.group_add_outlined,
                          label: 'Joining drops you onto the shared ride HUD',
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

InputDecoration _fieldDecoration({required String label, String? hint}) {
  return InputDecoration(
    labelText: label,
    labelStyle: NavTypography.caption,
    hintText: hint,
    hintStyle: NavTypography.caption,
    counterText: '',
    filled: true,
    fillColor: NavColors.parchment.withValues(alpha: 0.8),
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: NavColors.inkLineStrong, width: 1.3),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: NavColors.sepiaInk, width: 1.8),
    ),
  );
}

class _QrCard extends StatelessWidget {
  const _QrCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.children,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [NavColors.parchmentLight, NavColors.parchment],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: NavColors.sepiaInk, width: 1.3),
        boxShadow: const [
          BoxShadow(
            color: Color(0x2E4A3620),
            offset: Offset(0, 4),
            blurRadius: 12,
            spreadRadius: -4,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: NavColors.rust.withValues(alpha: 0.12),
                  border: Border.all(color: NavColors.inkLineStrong, width: 1),
                ),
                child: Icon(icon, size: 20, color: NavColors.rust),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title.toUpperCase(),
                      style: NavTypography.labelLarge.copyWith(
                        letterSpacing: 1.1,
                      ),
                    ),
                    Text(subtitle, style: NavTypography.caption),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }
}

class _HowRow extends StatelessWidget {
  const _HowRow({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: NavColors.sepiaInk.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: NavColors.inkLine, width: 1),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: NavColors.rust.withValues(alpha: 0.12),
            ),
            child: Icon(icon, size: 19, color: NavColors.rust),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(label, style: NavTypography.bodyMedium)),
        ],
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: NavColors.rust.withValues(alpha: 0.1),
        border: Border.all(color: NavColors.rust, width: 1.2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.warning_amber_rounded,
            color: NavColors.rust,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: NavTypography.bodySmall.copyWith(
                color: NavColors.rust,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _UpperCaseFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final upper = newValue.text.toUpperCase();
    if (upper == newValue.text) return newValue;
    return TextEditingValue(
      text: upper,
      selection: TextSelection.collapsed(offset: upper.length),
      composing: TextRange.empty,
    );
  }
}
