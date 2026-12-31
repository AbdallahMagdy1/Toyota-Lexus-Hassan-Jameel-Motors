import '../../core/theme/app_palette.dart';
import 'package:flutter/material.dart';

import '../../app/router/routes.dart';
import '../../core/utils/responsive.dart';
import '../layout/fold_layout.dart';
import 'side_safe_area.dart' show SideSafeArea;
import '../navigation/sheet_routes.dart' show CloseGlyph;

/// The in-screen back header used by every pushed page: back chevron
/// (walks [appBack]), centered bold title, optional trailing action —
/// one widget instead of the hand-copied Row on each screen.
/// Extra top gap for a page's first row on the iPhone Duo (cover / inner
/// landscape, where a side system column is present): the row would sit level
/// with the camera and the screen's rounded corner. Matches the 24 pt the
/// logo lockup of [AppHeader] keeps there. Zero everywhere else.
double duoTopGap(BuildContext context) =>
    SideSafeArea.navColumnOf(context) != null ? 18 : 0;

final class BackHeader extends StatelessWidget {
  const BackHeader({
    super.key,
    required this.title,
    this.trailing,
    this.showBack = true,
    this.onBack,
  });

  /// Optional in-page back (e.g. category → catalogue); defaults to the
  /// app's route back.
  final VoidCallback? onBack;

  /// False when the page is shown as a pane beside another (iPad list-
  /// detail) and has nothing to go back to.

  final String title;

  /// Optional end-side action; a 48-wide spacer keeps the title centered
  /// when absent.
  final Widget? trailing;

  final bool showBack;

  @override
  Widget build(BuildContext context) {
    // Fold_* boards (side rail): the title sits at the start, right after
    // the back button, in the larger page-title type.
    final fold = isFoldOpen(context);
    final duo = SideSafeArea.navColumnOf(context) != null;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        context.rs(duo ? 16 : 8),
        context.rs(6) + duoTopGap(context),
        context.rs(duo ? 16 : 8),
        0,
      ),
      child: Row(
        children: [
          // Mockup: the back chevron sits in a round surface button.
          if (showBack)
            Padding(
              padding: const EdgeInsets.all(2),
              child: BackDisc(onTap: onBack ?? () => appBack(context)),
            )
          else if (!fold)
            const SizedBox(width: 48),
          if (fold) SizedBox(width: context.rs(10)),
          Expanded(
            child: Text(
              title,
              textAlign: fold ? TextAlign.start : TextAlign.center,
              // r31 #40: a page title wraps at large text, never «…».
              style: TextStyle(
                fontSize: context.rf(fold ? 22 : 17),
                fontWeight: fold ? FontWeight.w800 : FontWeight.w700,
              ),
            ),
          ),
          trailing ??
              (fold ? const SizedBox.shrink() : const SizedBox(width: 48)),
        ],
      ),
    );
  }
}

/// The board's top-bar back button (`.topbar .iconbtn`): a 44px surface
/// disc with a 0.5px hairline ring and a soft drop shadow
/// (0 8px 24px rgba(0,0,0,.08)), chevron inside. Shared by [BackHeader]
/// and the pages that lay out their own top row (search).
final class BackDisc extends StatelessWidget {
  const BackDisc({
    super.key,
    required this.onTap,
    this.glass = false,
    this.close,
  });

  final VoidCallback onTap;

  /// Draw a close ✕ instead of the back chevron. Null = decide from the
  /// route: a page presented modally (`fullscreenDialog`: payment, the
  /// gateway, the visit rating…) closes; a pushed page goes back — the
  /// iOS convention, on every size (phone, Duo, Fold, iPad).
  final bool? close;

  /// Whether [context] sits in a page presented as a full-screen dialog.
  static bool isModalPage(BuildContext context) {
    final route = ModalRoute.of(context);
    return route is PageRoute && route.fullscreenDialog;
  }

  /// Over a photo (NewsArticle): the boards' translucent «liquid glass»
  /// disc (--lg) instead of the solid surface.
  final bool glass;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final asClose = close ?? isModalPage(context);
    final l = MaterialLocalizations.of(context);
    return Tooltip(
      message: asClose ? l.closeButtonTooltip : l.backButtonTooltip,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: AppPalette.of(context).shadow,
              blurRadius: 24,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: Material(
          color: glass
              ? scheme.surface.withValues(alpha: dark ? 0.86 : 0.74)
              : scheme.surface,
          shape: CircleBorder(
            side: BorderSide(
              width: 0.5,
              color: AppPalette.of(context).softEdge,
            ),
          ),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(
              width: 44,
              height: 44,
              child: asClose
                  ? const Center(child: CloseGlyph(size: 22))
                  : const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
            ),
          ),
        ),
      ),
    );
  }
}
