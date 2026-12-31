import 'package:flutter/material.dart';
import 'package:hj_mobile/core/theme/theme_factory.dart' show kAppFontFamily;
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/share/site_links.dart';

/// Sign-up, under the ID field: one line on why the national ID is asked
/// for (Absher verification of the account) and the privacy policy link —
/// trust at the hardest step of registration.
final class IdentityWhy extends StatelessWidget {
  const IdentityWhy({super.key, this.open});

  /// Opens the policy; defaults to the in-app browser.
  final Future<bool> Function(Uri uri)? open;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final muted = scheme.onSurfaceVariant;
    return Padding(
      padding: EdgeInsets.only(top: context.rs(Space.s)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.only(top: context.rs(Space.xxs)),
            child: ExcludeSemantics(
              child: Icon(Icons.lock_outline_rounded,
                  size: IconSizes.s, color: muted),
            ),
          ),
          SizedBox(width: context.rs(Space.s)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t.hSignUpIdWhy,
                  style: TextStyle(
                      fontSize: context.rf(TypeScale.small),
                      height: 1.5,
                      color: muted),
                ),
                TextButton(
                  key: const ValueKey('signup-privacy-link'),
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(TapTarget.min, TapTarget.min),
                    alignment: AlignmentDirectional.centerStart,
                    textStyle: TextStyle(fontFamily: kAppFontFamily,
                        fontSize: context.rf(TypeScale.small),
                        fontWeight: FontWeight.w700),
                  ),
                  onPressed: () => (open ??
                      (u) => launchUrl(u, mode: LaunchMode.inAppBrowserView))(
                    Uri.parse(kPrivacyPolicyUrl),
                  ),
                  child: Text(t.linkPrivacy),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
