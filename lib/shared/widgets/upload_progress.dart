import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../../core/design/tokens.dart';
import '../../core/format/app_numbers.dart';
import '../../l10n/app_localizations.dart';

/// Backlog #69 — the overall progress of ONE upload request (the sell-car
/// and complaint photos travel inside one JSON body, so there is no
/// per-photo progress to show honestly).
///
/// Fed by Dio's `onSendProgress` ([onSend]); [value] is the sent fraction
/// 0–1, or null while the total is unknown (an indeterminate bar). One
/// instance per request: its [cancelToken] is single use.
final class UploadProgress extends ValueNotifier<double?> {
  UploadProgress() : super(null);

  /// Cancels the request ([cancel]).
  final CancelToken cancelToken = CancelToken();

  /// Whether the person cancelled (the screen then shows no error).
  bool get cancelled => cancelToken.isCancelled;

  /// Dio's `onSendProgress`.
  void onSend(int sent, int total) {
    final next = total > 0 ? (sent / total).clamp(0.0, 1.0) : null;
    if (next != value) value = next;
  }

  void cancel() {
    if (!cancelToken.isCancelled) cancelToken.cancel('cancelled by user');
  }
}

/// The bar above a sticky CTA while [progress] uploads: «جارٍ رفع الصور
/// ٤٢٪» with a determinate bar (indeterminate while the size is unknown)
/// and a «إلغاء» button on a 44 pt target. Announced as a live region.
final class UploadProgressBar extends StatelessWidget {
  const UploadProgressBar({
    super.key,
    required this.progress,
    required this.onCancel,
  });

  final UploadProgress progress;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return ValueListenableBuilder<double?>(
      valueListenable: progress,
      builder: (context, v, _) {
        final pct = v == null ? null : (v * 100).round();
        final label = pct == null
            ? t.uploadSending
            : t.uploadProgress(formatNumber(pct));
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(
            children: [
              Expanded(
                child: Semantics(
                  liveRegion: true,
                  label: label,
                  child: ExcludeSemantics(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          label,
                          style: TextStyle(
                            fontSize: TypeScale.small,
                            fontWeight: FontWeight.w600,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: Corners.pill,
                          child: LinearProgressIndicator(
                            key: const ValueKey('upload-progress'),
                            value: v,
                            minHeight: 6,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              TextButton(
                style: TextButton.styleFrom(
                  minimumSize: const Size(TapTarget.min, TapTarget.min),
                ),
                onPressed: progress.cancelled ? null : onCancel,
                child: Text(t.uploadCancel),
              ),
            ],
          ),
        );
      },
    );
  }
}
