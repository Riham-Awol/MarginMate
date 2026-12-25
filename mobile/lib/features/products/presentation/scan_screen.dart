import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../app/providers.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/error_messages.dart';
import '../../../core/utils/validators.dart';
import '../../../shared/widgets/message_banner.dart';
import '../../business/application/business_context.dart';

/// Builds the live camera view. Calls `onCode` for each barcode read. Replaced in tests,
/// where there is no camera.
typedef ScannerViewBuilder = Widget Function(BuildContext context, void Function(String code) onCode);

final scannerViewProvider = Provider<ScannerViewBuilder>(
  (ref) =>
      (context, onCode) => _CameraView(onCode: onCode),
);

class _CameraView extends StatefulWidget {
  const _CameraView({required this.onCode});

  final void Function(String code) onCode;

  @override
  State<_CameraView> createState() => _CameraViewState();
}

class _CameraViewState extends State<_CameraView> {
  final _controller = MobileScannerController(detectionSpeed: DetectionSpeed.noDuplicates);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return MobileScanner(
      controller: _controller,
      onDetect: (capture) {
        final code = capture.barcodes.map((b) => b.rawValue).whereType<String>().firstOrNull;
        if (code != null && code.trim().isNotEmpty) widget.onCode(code.trim());
      },
      // No camera, permission denied, or unsupported device: say so; typing the code still works.
      errorBuilder: (context, _) => Container(
        color: AppColors.navy,
        alignment: Alignment.center,
        padding: const EdgeInsets.all(Space.xl),
        child: Text(
          l.cameraUnavailable,
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white),
        ),
      ),
    );
  }
}

/// Scan or type a barcode/SKU.
///
/// - [pickOnly]: return the code to the previous screen (filling a barcode field).
/// - otherwise: open the matching product, or offer to create one with that code.
class ScanScreen extends ConsumerStatefulWidget {
  const ScanScreen({super.key, this.pickOnly = false});

  final bool pickOnly;

  @override
  ConsumerState<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends ConsumerState<ScanScreen> {
  final _code = TextEditingController();
  final _form = GlobalKey<FormState>();
  bool _busy = false;

  /// Set once a code has been used. The camera can report it again before this screen has closed,
  /// and leaving twice would also close the screen underneath (losing a half-filled product form).
  bool _leaving = false;
  String? _notFound;
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _handle(String code) async {
    if (_busy || _leaving || !mounted) return;
    if (widget.pickOnly) {
      _leaving = true;
      context.pop(code);
      return;
    }
    final business = ref.read(activeBusinessProvider);
    if (business == null) return;
    setState(() {
      _busy = true;
      _notFound = null;
      _error = null;
      _code.text = code;
    });
    try {
      final found = await ref.read(catalogRepositoryProvider).lookup(business.id, code);
      if (!mounted) return;
      if (found == null) {
        setState(() => _notFound = code);
      } else {
        _leaving = true;
        context.pushReplacement('/products/${found.$1.id}');
      }
    } on Object catch (e) {
      if (mounted) setState(() => _error = errorMessage(AppLocalizations.of(context), e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final canWrite = ref.watch(permissionsProvider).contains('products.write');
    final camera = ref.watch(scannerViewProvider);

    void submit() {
      if (_form.currentState!.validate()) _handle(_code.text.trim());
    }

    return Scaffold(
      appBar: AppBar(title: Text(l.scanTitle)),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(child: ClipRect(child: camera(context, _handle))),
            Padding(
              padding: const EdgeInsets.all(Space.lg),
              child: Form(
                key: _form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_busy) const LinearProgressIndicator(),
                    if (_error != null) MessageBanner(message: _error!, tone: BannerTone.error),
                    if (_notFound != null)
                      MessageBanner(
                        key: const Key('scan.notFound'),
                        message: l.productNotFoundForCode(_notFound!),
                        tone: BannerTone.warning,
                        action: canWrite
                            ? TextButton(
                                key: const Key('scan.addNew'),
                                onPressed: () => context.pushReplacement('/products/new?barcode=${Uri.encodeQueryComponent(_notFound!)}'),
                                child: Text(l.addWithCode),
                              )
                            : null,
                      ),
                    const SizedBox(height: Space.sm),
                    Text(l.enterCodeManually, style: Theme.of(context).textTheme.labelLarge),
                    const SizedBox(height: 6),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: TextFormField(
                            key: const Key('scan.code'),
                            controller: _code,
                            textInputAction: TextInputAction.search,
                            onFieldSubmitted: (_) => submit(),
                            validator: (v) => Validators(l).required(v) ?? Validators(l).productCode(v),
                            decoration: InputDecoration(hintText: l.codeInputLabel),
                          ),
                        ),
                        const SizedBox(width: Space.sm),
                        SizedBox(
                          height: 52,
                          child: FilledButton(key: const Key('scan.find'), onPressed: _busy ? null : submit, child: Text(widget.pickOnly ? l.useCode : l.find)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
