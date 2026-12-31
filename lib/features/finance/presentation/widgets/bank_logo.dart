import '../../../../core/design/data_colors.dart';
import 'package:flutter/material.dart';

import '../../../../shared/widgets/app_media.dart';

/// A bank's logo (the backend's `bank.logo` URL) in a fixed-height,
/// contained slot: white plate (logos are drawn for light backgrounds, so
/// they stay legible in dark mode too), the logo scaled down to fit without
/// cropping, and the bank's initial when there is no URL or it fails to
/// load. Every finance screen uses this so the logos line up the same way.
final class BankLogo extends StatelessWidget {
  const BankLogo({
    super.key,
    required this.url,
    required this.name,
    this.height = 40,
    this.width,
    this.radius = 10,
  });

  final String? url;

  /// Bank name — the fallback initial and the semantics label.
  final String name;

  /// Slot height; the logo is contained inside it with a small inset.
  final double height;

  /// Slot width; defaults to 1.6 × height (most bank marks are wide).
  final double? width;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final w = width ?? height * 1.6;
    final initial = name.trim().isEmpty ? '?' : name.trim().characters.first;
    final fallback = Center(
      child: Text(
        initial,
        // A logo stand-in, sized to its slot; the name is in Semantics.
        textScaler: TextScaler.noScaling,
        style: TextStyle(
          fontSize: height * 0.42,
          fontWeight: FontWeight.w800,
          color: DataColors.bankInitials,
          height: 1,
        ),
      ),
    );
    return Semantics(
      image: true,
      label: name,
      child: Container(
        width: w,
        height: height,
        padding: EdgeInsets.all(height * 0.12),
        decoration: BoxDecoration(
          color: DataColors.bankPlate,
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(color: scheme.outlineVariant),
        ),
        // MediaKind.bankLogo: contained on the white plate; the initial
        // when there is no logo or it fails.
        child: AppMedia(
          kind: MediaKind.bankLogo,
          url: url,
          decodeWidth: w,
          fallback: fallback,
        ),
      ),
    );
  }
}
