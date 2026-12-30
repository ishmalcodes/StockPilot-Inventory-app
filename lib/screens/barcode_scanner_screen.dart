import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../main.dart';
import '../widgets/saas_ui.dart';

/// Outcome returned when closing [BarcodeScannerScreen].
class ScannerOutcome {
  final String? code;
  final bool manualEntry;

  const ScannerOutcome.scanned(this.code) : manualEntry = false;
  const ScannerOutcome.manual()
      : code = null,
        manualEntry = true;
}

/// Responsive camera scanner screen for barcodes & QR codes.
/// Supports torch, camera switching, camera permission error recovery,
/// and manual barcode/product entry fallback.
class BarcodeScannerScreen extends StatefulWidget {
  const BarcodeScannerScreen({super.key});

  @override
  State<BarcodeScannerScreen> createState() => _BarcodeScannerScreenState();
}

class _BarcodeScannerScreenState extends State<BarcodeScannerScreen> {
  final MobileScannerController _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.normal,
  );
  bool _handled = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_handled) return;
    for (final b in capture.barcodes) {
      final raw = (b.rawValue ?? '').trim();
      if (raw.isNotEmpty) {
        _handled = true;
        _controller.stop();
        Navigator.of(context).pop(ScannerOutcome.scanned(raw));
        return;
      }
    }
  }

  Future<void> _enterCodeManually() async {
    final ctrl = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final code = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        backgroundColor: AppColors.surfaceWhite,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Enter barcode or QR text',
          style: TextStyle(
            color: AppColors.textCharcoal,
            fontWeight: FontWeight.bold,
            fontSize: 17,
          ),
        ),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: ctrl,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'Barcode number',
              hintText: 'e.g. 748927058017',
              prefixIcon: Icon(Icons.qr_code_2),
            ),
            validator: (v) => (v == null || v.trim().isEmpty)
                ? 'Enter a barcode number'
                : null,
            onFieldSubmitted: (_) {
              if (formKey.currentState!.validate()) {
                Navigator.pop(ctx, ctrl.text.trim());
              }
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'Cancel',
              style: TextStyle(color: AppColors.textMuted),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(ctx, ctrl.text.trim());
              }
            },
            child: const Text('Look up'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (!mounted || code == null || code.isEmpty || _handled) return;
    _handled = true;
    Navigator.of(context).pop(ScannerOutcome.scanned(code));
  }

  String _friendlyCameraError(MobileScannerException error) {
    switch (error.errorCode) {
      case MobileScannerErrorCode.permissionDenied:
        return 'Camera permission was denied. Allow camera access in your device or browser settings to scan barcodes, or enter the code manually below.';
      case MobileScannerErrorCode.unsupported:
        return 'Live camera scanning is not supported in this browser or context. Try using HTTPS / mobile app, or enter the barcode manually.';
      default:
        return error.errorDetails?.message?.isNotEmpty == true
            ? error.errorDetails!.message!
            : 'Could not start the camera (${error.errorCode.name}). You can still type the barcode or add the product manually.';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundCream,
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Scan Product'),
            Text(
              'Barcode & QR lookup',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
        actions: [
          ValueListenableBuilder<MobileScannerState>(
            valueListenable: _controller,
            builder: (context, state, _) {
              final torch = state.torchState;
              final unavailable = torch == TorchState.unavailable;
              return IconButton(
                tooltip: torch == TorchState.on ? 'Turn flash off' : 'Flash',
                icon: Icon(
                  unavailable
                      ? Icons.flash_off_outlined
                      : (torch == TorchState.on
                          ? Icons.flash_on
                          : Icons.flash_off),
                  color: torch == TorchState.on
                      ? AppColors.warningAmber
                      : AppColors.textCharcoal,
                ),
                onPressed: unavailable ? null : () => _controller.toggleTorch(),
              );
            },
          ),
          ValueListenableBuilder<MobileScannerState>(
            valueListenable: _controller,
            builder: (context, state, _) {
              final isFront = state.cameraDirection == CameraFacing.front;
              return IconButton(
                tooltip: 'Switch camera',
                icon: Icon(
                  isFront ? Icons.camera_front : Icons.cameraswitch_outlined,
                ),
                onPressed: () => _controller.switchCamera(),
              );
            },
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Column(
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(24),
                      child: Container(
                        decoration: BoxDecoration(
                          color: AppColors.surfaceWhite,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: SaasStyle.border),
                          boxShadow: SaasStyle.cardShadow,
                        ),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            MobileScanner(
                              controller: _controller,
                              onDetect: _onDetect,
                              errorBuilder: (context, error) {
                                return Center(
                                  child: SingleChildScrollView(
                                    padding: const EdgeInsets.all(24),
                                    child: ConstrainedBox(
                                      constraints:
                                          const BoxConstraints(maxWidth: 420),
                                      child: SaasCard(
                                        padding: const EdgeInsets.all(24),
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Container(
                                              width: 60,
                                              height: 60,
                                              decoration: BoxDecoration(
                                                color: AppColors.errorRedLight,
                                                borderRadius:
                                                    BorderRadius.circular(18),
                                                border: Border.all(
                                                  color: AppColors.errorRed
                                                      .withAlpha(90),
                                                ),
                                              ),
                                              child: const Icon(
                                                Icons.videocam_off_outlined,
                                                size: 30,
                                                color: AppColors.errorRed,
                                              ),
                                            ),
                                            const SizedBox(height: 16),
                                            const Text(
                                              'Camera unavailable',
                                              style: TextStyle(
                                                fontSize: 18,
                                                fontWeight: FontWeight.w700,
                                                color: AppColors.textCharcoal,
                                              ),
                                            ),
                                            const SizedBox(height: 8),
                                            Text(
                                              _friendlyCameraError(error),
                                              textAlign: TextAlign.center,
                                              style: const TextStyle(
                                                fontSize: 13,
                                                height: 1.45,
                                                color: AppColors.textMuted,
                                              ),
                                            ),
                                            const SizedBox(height: 20),
                                            Wrap(
                                              spacing: 10,
                                              runSpacing: 10,
                                              alignment: WrapAlignment.center,
                                              children: [
                                                OutlinedButton.icon(
                                                  onPressed: () =>
                                                      _controller.start(),
                                                  icon: const Icon(
                                                      Icons.refresh_rounded,
                                                      size: 18),
                                                  label: const Text(
                                                      'Retry camera'),
                                                ),
                                                ElevatedButton.icon(
                                                  onPressed: _enterCodeManually,
                                                  icon: const Icon(
                                                      Icons.keyboard_outlined,
                                                      size: 18),
                                                  label: const Text(
                                                      'Type barcode'),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                            // Top status pill
                            Positioned(
                              top: 16,
                              left: 16,
                              right: 16,
                              child: IgnorePointer(
                                child: ValueListenableBuilder<MobileScannerState>(
                                  valueListenable: _controller,
                                  builder: (context, state, _) {
                                    if (state.error != null) {
                                      return const SizedBox.shrink();
                                    }
                                    return Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        SaasStatusBadge(
                                          label: _handled
                                              ? 'Code detected'
                                              : 'Scanner ready',
                                          backgroundColor: AppColors
                                              .backgroundCream
                                              .withAlpha(220),
                                          foregroundColor: _handled
                                              ? AppColors.primarySageDark
                                              : AppColors.textCharcoal,
                                          showDot: true,
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 5,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.backgroundCream
                                                .withAlpha(220),
                                            borderRadius:
                                                BorderRadius.circular(100),
                                            border: Border.all(
                                              color: SaasStyle.border,
                                            ),
                                          ),
                                          child: const Text(
                                            'EAN · UPC · QR',
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                              color: AppColors.textMuted,
                                            ),
                                          ),
                                        ),
                                      ],
                                    );
                                  },
                                ),
                              ),
                            ),
                            // Corner-bracket viewfinder overlay
                            IgnorePointer(
                              child: Center(
                                child: LayoutBuilder(
                                  builder: (context, constraints) {
                                    final boxW = (constraints.maxWidth * 0.74)
                                        .clamp(190.0, 310.0);
                                    final boxH =
                                        (boxW * 0.64).clamp(136.0, 216.0);
                                    return SizedBox(
                                      width: boxW,
                                      height: boxH,
                                      child: CustomPaint(
                                        painter: _ScannerReticlePainter(
                                          frameColor: AppColors.primarySage,
                                          accentColor: AppColors.secondaryPink,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ),
                            // Bottom instruction pill
                            Positioned(
                              left: 16,
                              right: 16,
                              bottom: 16,
                              child: IgnorePointer(
                                child: Center(
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 9,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.backgroundCream
                                          .withAlpha(225),
                                      borderRadius: BorderRadius.circular(14),
                                      border:
                                          Border.all(color: SaasStyle.border),
                                    ),
                                    child: const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.center_focus_strong_rounded,
                                          size: 16,
                                          color: AppColors.primarySage,
                                        ),
                                        SizedBox(width: 8),
                                        Flexible(
                                          child: Text(
                                            'Align barcode or QR code inside the frame',
                                            textAlign: TextAlign.center,
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                              color: AppColors.textCharcoal,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                // Fallback action bar
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: SaasCard(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _enterCodeManually,
                            icon: const Icon(Icons.keyboard_outlined, size: 18),
                            label: const Text('Type Barcode'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () {
                              if (_handled) return;
                              _handled = true;
                              Navigator.of(context)
                                  .pop(const ScannerOutcome.manual());
                            },
                            icon: const Icon(Icons.edit_note_rounded, size: 20),
                            label: const Text('Add Manually'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ScannerReticlePainter extends CustomPainter {
  final Color frameColor;
  final Color accentColor;

  const _ScannerReticlePainter({
    required this.frameColor,
    required this.accentColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final subtleRect = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(18),
    );
    canvas.drawRRect(
      subtleRect,
      Paint()
        ..color = frameColor.withAlpha(45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    final cornerPaint = Paint()
      ..color = frameColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round;

    const c = 26.0;
    final w = size.width;
    final h = size.height;

    // Top-left
    canvas.drawPath(
      Path()
        ..moveTo(0, c)
        ..lineTo(0, 12)
        ..quadraticBezierTo(0, 0, 12, 0)
        ..lineTo(c, 0),
      cornerPaint,
    );
    // Top-right
    canvas.drawPath(
      Path()
        ..moveTo(w - c, 0)
        ..lineTo(w - 12, 0)
        ..quadraticBezierTo(w, 0, w, 12)
        ..lineTo(w, c),
      cornerPaint,
    );
    // Bottom-left
    canvas.drawPath(
      Path()
        ..moveTo(0, h - c)
        ..lineTo(0, h - 12)
        ..quadraticBezierTo(0, h, 12, h)
        ..lineTo(c, h),
      cornerPaint,
    );
    // Bottom-right
    canvas.drawPath(
      Path()
        ..moveTo(w - c, h)
        ..lineTo(w - 12, h)
        ..quadraticBezierTo(w, h, w, h - 12)
        ..lineTo(w, h - c),
      cornerPaint,
    );

    // Subtle horizontal scan guide line
    final guidePaint = Paint()
      ..shader = LinearGradient(
        colors: [
          accentColor.withAlpha(0),
          accentColor.withAlpha(190),
          frameColor.withAlpha(190),
          frameColor.withAlpha(0),
        ],
      ).createShader(Rect.fromLTWH(16, h / 2, w - 32, 2))
      ..strokeWidth = 2;
    canvas.drawLine(
      Offset(18, h / 2),
      Offset(w - 18, h / 2),
      guidePaint,
    );
  }

  @override
  bool shouldRepaint(covariant _ScannerReticlePainter oldDelegate) =>
      oldDelegate.frameColor != frameColor ||
      oldDelegate.accentColor != accentColor;
}
