import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/design/tokens.dart';
import '../../core/utils/responsive.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/widgets/app_media.dart';
import 'content_models.dart';

/// Opens a social link outside the app (the network's own app, else the
/// browser). Injectable for tests.
typedef SocialOpener = Future<bool> Function(Uri uri);

Future<bool> _openExternal(Uri uri) =>
    launchUrl(uri, mode: LaunchMode.externalApplication);

/// «تابعنا»: the company's social accounts from ContactPageDto.socials.
/// Each is a 44 pt round button showing the dashboard's logo for the
/// network (AppMedia payLogo plate; a globe glyph when it has none), named
/// for screen readers and opened externally. Hidden when there are none.
final class ContactSocialsRow extends StatelessWidget {
  const ContactSocialsRow({
    super.key,
    required this.socials,
    required this.lang,
    this.open = _openExternal,
  });

  final List<ContactSocial> socials;
  final String lang;
  final SocialOpener open;

  @override
  Widget build(BuildContext context) {
    if (socials.isEmpty) return const SizedBox.shrink();
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            t.cntFollowUs,
            style: TextStyle(
              fontSize: context.rf(TypeScale.small),
              fontWeight: FontWeight.w600,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ),
        const SizedBox(height: Space.s),
        Wrap(
          spacing: Space.m,
          runSpacing: Space.m,
          children: [
            for (final s in socials)
              _SocialButton(
                social: s,
                label: s.name(lang).isNotEmpty ? s.name(lang) : s.link.host,
                onTap: () => open(s.link),
              ),
          ],
        ),
      ],
    );
  }
}

final class _SocialButton extends StatelessWidget {
  const _SocialButton({
    required this.social,
    required this.label,
    required this.onTap,
  });

  final ContactSocial social;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final glyph = Icon(
      Icons.public_rounded,
      size: IconSizes.m,
      color: scheme.onSurfaceVariant,
    );
    return Semantics(
      button: true,
      link: true,
      label: label,
      excludeSemantics: true,
      child: Tooltip(
        message: label,
        child: Material(
          color: scheme.surface,
          shape: CircleBorder(side: BorderSide(color: scheme.outlineVariant)),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: SizedBox.square(
              dimension: TapTarget.min,
              child: Padding(
                padding: const EdgeInsets.all(Space.s + Space.xxs),
                child: social.image == null
                    ? glyph
                    : AppMedia(
                        kind: MediaKind.payLogo,
                        url: social.image,
                        fallback: glyph,
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
