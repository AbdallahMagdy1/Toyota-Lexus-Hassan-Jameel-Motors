import '../../../../shared/widgets/segment_style.dart';
import '../../../../core/theme/app_palette.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show TextInputFormatter;
import '../../../protection/presentation/widgets/top_down_car.dart'
    show protBrandInk;
import '../../../../core/theme/theme_factory.dart'
    show hairlineOf, kAppFontFamily;

import '../../../../core/utils/responsive.dart';
import '../../../../shared/widgets/ltr_input.dart' show ltrValueAlign;
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/navigation/sheet_routes.dart'
    show SheetHandle, showAppModalSheet;
import '../../../../core/design/tokens.dart';
import '../../../../shared/widgets/app_media.dart';
import '../../../../shared/widgets/action_pair.dart';

/// Small building blocks shared by the profile-hub sheets.

/// Bilingual literal for the few strings that have no l10n key (the app
/// already does this for one-off strings, e.g. the side-menu group labels).
String bi(String lang, {required String ar, required String en}) =>
    lang == 'ar' ? ar : en;

/// Board `--err`: #D7263D light / #FF6B78 dark.
Color _errInk(BuildContext context) =>
    Theme.of(context).colorScheme.error;

/// Labeled input in the app's style: visible label ABOVE the field, themed
/// OutlineInputBorder field, error below.
final class ProfileField extends StatelessWidget {
  const ProfileField({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.errorText,
    this.obscure = false,
    this.keyboardType,
    this.textInputAction = TextInputAction.next,
    this.autofillHints,
    this.suffix,
    this.textDirection,
    this.maxLines = 1,
    this.enabled = true,
    this.onChanged,
    this.labelNote,
    this.helper,
    this.inputFormatters,
  });

  /// Formatters for the value (phone grouping, thousands separators).
  final List<TextInputFormatter>? inputFormatters;

  /// Regular-weight note after the bold label (mockup «(اختياري)»).
  final String? labelNote;

  /// Muted 12px line under the field.
  final String? helper;

  final String label;
  final TextEditingController controller;
  final String? hint;
  final String? errorText;
  final bool obscure;
  final TextInputType? keyboardType;
  final TextInputAction textInputAction;
  final List<String>? autofillHints;
  final Widget? suffix;
  final TextDirection? textDirection;
  final int maxLines;
  final bool enabled;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          // Board `.field label`: flush with the field, 6px above it, 13px
          // bold on a 25px line (like AuthTextField).
          padding: EdgeInsetsDirectional.only(bottom: context.rs(6)),
          child: Text.rich(
            TextSpan(
              text: label,
              children: [
                if (labelNote != null)
                  TextSpan(
                    text: ' $labelNote',
                    style: const TextStyle(fontWeight: FontWeight.w400),
                  ),
              ],
            ),
            style: TextStyle(
              fontSize: context.rf(TypeScale.label),
              height: 1.9,
              fontWeight: FontWeight.w700,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ),
        TextField(
          controller: controller,
          enabled: enabled,
          obscureText: obscure,
          keyboardType: keyboardType,
          textInputAction: textInputAction,
          autofillHints: autofillHints,
          textDirection: textDirection,
          // A Latin value (phone, e-mail) stays LTR but sits on the
          // start edge, right-aligned in Arabic, as on the boards.
          textAlign: textDirection == TextDirection.ltr
              ? ltrValueAlign(context)
              : TextAlign.start,
          inputFormatters: inputFormatters,
          maxLines: maxLines,
          autocorrect: false,
          onChanged: onChanged,
          decoration: InputDecoration(
            hintText: hint,
            // The message is drawn below (board `.err-msg`); this only
            // turns the border to the error ring.
            error: errorText == null ? null : const SizedBox.shrink(),
            suffixIcon: suffix,
          ),
        ),
        if (errorText != null)
          // Board `.err-msg`: 16px alert icon, 6px gap, 13px bold, flush
          // with the field, 6px under it — icon + text, never colour alone.
          Semantics(
            liveRegion: true,
            child: Padding(
              padding: EdgeInsets.only(top: context.rs(6)),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Icon(
                      Icons.error_outline_rounded,
                      size: IconSizes.s,
                      color: _errInk(context),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      errorText!,
                      style: TextStyle(
                        fontSize: context.rf(TypeScale.label),
                        height: 1.45,
                        fontWeight: FontWeight.w700,
                        color: _errInk(context),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        if (helper != null && errorText == null)
          Padding(
            padding: EdgeInsetsDirectional.only(top: context.rs(6)),
            child: Text(
              helper!,
              style: TextStyle(
                fontSize: context.rf(TypeScale.small),
                height: 1.5,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
      ],
    );
  }
}

/// Full-width primary action with a busy spinner — every sheet's save.
final class ProfileSaveButton extends StatelessWidget {
  const ProfileSaveButton({
    super.key,
    required this.label,
    required this.busy,
    required this.onPressed,
    this.destructive = false,
    this.enabled = true,
    this.secondary = false,
  });

  final String label;
  final bool busy;
  final VoidCallback onPressed;
  final bool destructive;

  /// Mockup `.btn-s`: grey 48px button (per-field saves).
  final bool secondary;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return FilledButton(
      // Mockup `.btn`: 52px (48 secondary), radius 12, 17px (16) bold.
      style: FilledButton.styleFrom(
        minimumSize: Size.fromHeight(secondary ? 48 : 52),
        // Board `.btn-s`: white surface, 1px line border, ink text.
        backgroundColor: destructive
            ? scheme.error
            : secondary
            ? scheme.surface
            : null,
        side: secondary ? BorderSide(color: scheme.outline) : null,
        foregroundColor: destructive
            ? scheme.onError
            : secondary
            ? scheme.onSurface
            : null,
        shape: RoundedRectangleBorder(borderRadius: Corners.control),
        textStyle: TextStyle(
          fontFamily: kAppFontFamily,
          fontSize: context.rf(secondary ? 16 : 17),
          fontWeight: FontWeight.w700,
        ),
      ),
      onPressed: (busy || !enabled) ? null : onPressed,
      child: busy
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2.4),
            )
          : Text(label),
    );
  }
}

/// Opens a profile sheet the app's way: root navigator (covers the shell's
/// bottom nav), scroll-controlled, top radius 24, keyboard-aware.
Future<T?> showProfileSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) {
  return showAppModalSheet<T>(
    context,
    // Mockup sheets (ContactData / Password): white surface.
    backgroundColor: Theme.of(context).colorScheme.surface,
    builder: builder,
  );
}

/// Handle + title row + scrollable body + pinned-in-scroll footer, padded
/// above the keyboard — the shared chrome of every profile sheet.
final class ProfileSheetShell extends StatelessWidget {
  const ProfileSheetShell({
    super.key,
    required this.title,
    required this.children,
    this.icon,
    this.maxHeightFactor = 0.88,
  });

  final String title;
  final List<Widget> children;
  final IconData? icon;
  final double maxHeightFactor;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * maxHeightFactor,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SheetHandle(),
            Padding(
              padding: EdgeInsets.fromLTRB(
                context.rs(20),
                context.rs(8),
                context.rs(20),
                0,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: TextStyle(
                        fontSize: context.rf(TypeScale.title),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  // Mockup: a 44px grey close disc.
                  Semantics(
                    button: true,
                    label: MaterialLocalizations.of(context).closeButtonTooltip,
                    excludeSemantics: true,
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () => Navigator.of(context).pop(),
                      child: Container(
                        width: 44,
                        height: 44,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: scheme.surfaceContainerHighest,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.close_rounded, size: IconSizes.m),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  context.rs(20),
                  context.rs(10),
                  context.rs(20),
                  context.rs(34),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: children,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Mockup confirm dialog (Set_SignOut / DeleteConfirm): 318px card, 26px
/// radius, a 48px soft-brand icon disc, bold title, muted body, then
/// «إلغاء» + the action side by side (48px). Returns true on confirm;
/// a barrier tap / back returns false.
Future<bool> showBoardConfirm(
  BuildContext context, {
  required IconData icon,
  required String title,
  required String body,
  required String cancel,
  required String confirm,
  bool destructive = false,

  /// Flip a directional glyph (e.g. sign-out) in right-to-left text.
  bool mirrorIconInRtl = false,
}) async {
  final ok = await showDialog<bool>(
    context: context,
    barrierColor: MediaInk.scrim.withValues(alpha: 0.44),
    builder: (ctx) {
      final scheme = Theme.of(ctx).colorScheme;
      // Board: icon in `--brand-ink`; a destructive action fills with it.
      final brandInk = protBrandInk(ctx);
      const label = TextStyle(
        fontFamily: kAppFontFamily,
        fontSize: TypeScale.button,
        fontWeight: FontWeight.w700,
      );
      return Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 24),
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: Corners.sheet),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 318),
          // Large text on a short window: the dialog scrolls, never clips.
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: scheme.primary.withValues(alpha: 0.10),
                  ),
                  child: Transform.flip(
                    flipX:
                        mirrorIconInRtl &&
                        Directionality.of(ctx) == TextDirection.rtl,
                    child: Icon(icon, size: IconSizes.l, color: brandInk),
                  ),
                ),
                const SizedBox(height: 10),
                // Own nodes, so readers (and the harness) get the dialog copy.
                Semantics(
                  container: true,
                  header: false,
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: TypeScale.title,
                      height: 1.4,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Semantics(
                  container: true,
                  child: Text(
                    body,
                    style: TextStyle(
                      fontSize: TypeScale.label,
                      height: 1.65,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                // Owner 11-02: equal width side by side while both labels
                // fit one line; stacked (the action on top) otherwise.
                ActionPair(
                  secondaryLabel: cancel,
                  primaryLabel: confirm,
                  labelStyle: label,
                  hPadding: 8,
                  secondary: FilledButton.tonal(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      // Board `.btn-s`: white with a line border; dark
                      // `.btn-s`: --surface2 with the --line hairline
                      // (Dark_Set_SignOut: a filled pill, not a link).
                      side: BorderSide(color: hairlineOf(scheme)),
                      backgroundColor: scheme.brightness == Brightness.dark
                          ? scheme.surfaceContainerHighest
                          : scheme.surface,
                      foregroundColor: scheme.onSurface,
                      // The brand family: a bare TextStyle here drops it and
                      // the Arabic label rendered blank on web.
                      textStyle: label,
                    ),
                    onPressed: () => Navigator.of(ctx).pop(false),
                    child: Text(cancel, textAlign: TextAlign.center),
                  ),
                  primary: FilledButton(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      backgroundColor: destructive ? brandInk : null,
                      foregroundColor: destructive ? scheme.surface : null,
                      textStyle: label,
                    ),
                    onPressed: () => Navigator.of(ctx).pop(true),
                    child: Text(confirm, textAlign: TextAlign.center),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
  return ok ?? false;
}

/// Mockup AccPhoto / ComplaintPhoto: a full-screen dark viewer — close disc
/// at the top end, the photo centred (pinch to zoom), an optional bold
/// caption under it, and the "pinch · tap to close" hint at the bottom.
Future<void> showPhotoViewer(
  BuildContext context,
  ImageProvider image, {
  String? caption,
  bool square = false,
}) {
  return showDialog<void>(
    context: context,
    useRootNavigator: true,
    // Full-screen viewers stay fully dark (owner rule).
    barrierColor: MediaInk.scrim,
    builder: (ctx) {
      final t = AppLocalizations.of(ctx);
      void close() => Navigator.of(ctx).pop();
      return Material(
        type: MaterialType.transparency,
        child: SafeArea(
          child: Stack(
            children: [
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: close,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // MediaKind.viewer fills the room it gets: the photo
                      // whole and centred, the caption under it.
                      Flexible(
                        child: InteractiveViewer(
                          // Mockup AccPhoto: the avatar as a square inset 16
                          // from the edges (radius 4), cropped to fill.
                          child: square
                              ? Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                  ),
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      maxWidth: 480,
                                    ),
                                    child: AppMedia.image(
                                      kind: MediaKind.photo,
                                      image: image,
                                      framed: true,
                                      radius: Radii.hairline,
                                      paintStage: false,
                                      decodeWidth: 480,
                                    ),
                                  ),
                                )
                              : AppMedia.image(
                                  kind: MediaKind.viewer,
                                  image: image,
                                ),
                        ),
                      ),
                      // The gesture hint follows in the flow (under the
                      // caption), never drawn over it at large text.
                      if (caption != null)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(24, 14, 24, 0),
                          child: Text(
                            caption,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: MediaInk.onMedia,
                              fontSize: TypeScale.bodyLarge,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                        child: Text(
                          t.pfPhotoHint,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: MediaInk.onMedia.withValues(alpha: 0.72),
                            fontSize: TypeScale.label,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              PositionedDirectional(
                top: 10,
                end: 12,
                child: Semantics(
                  button: true,
                  label: MaterialLocalizations.of(ctx).closeButtonTooltip,
                  excludeSemantics: true,
                  child: Material(
                    color: MediaInk.onMedia.withValues(alpha: 0.14),
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: close,
                      child: const SizedBox(
                        width: 44,
                        height: 44,
                        child: Icon(
                          Icons.close_rounded,
                          size: IconSizes.m,
                          color: MediaInk.onMedia,
                        ),
                      ),
                    ),
                  ),
                ),
              ),

            ],
          ),
        ),
      );
    },
  );
}

/// Mockup `.seg`: grey track, the selected option raised on white, 44px.
final class BoardSegmented<T> extends StatelessWidget {
  const BoardSegmented({
    super.key,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final T value;
  final List<(T, String)> options;
  final ValueChanged<T> onChanged;

  /// The shared segmented control (raised thumb + check + bold,
  /// `selected`); stacks when a label would wrap in its share.
  @override
  Widget build(BuildContext context) => SegmentTrack(
    labels: [for (final (_, text) in options) text],
    selected: options.indexWhere((o) => o.$1 == value),
    fontSize: TypeScale.body,
    onSelected: (i) => onChanged(options[i].$1),
  );
}
