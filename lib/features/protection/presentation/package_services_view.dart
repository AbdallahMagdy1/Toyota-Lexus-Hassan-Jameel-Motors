import 'package:flutter/material.dart';

import '../../../core/design/tokens.dart';
import '../../../core/utils/responsive.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/icons/hj_icons.dart';
import '../../../shared/widgets/condensed_list.dart';
import '../domain/package_services.dart';

/// «كل ما تشمله الباقة» on the package detail: the server description as
/// services (title from its own first clause, the rest of the sentence
/// under it, parts as chips) and the free-services / features sections as
/// collapsed lists. Two columns when the panel is wide (iPad).
final class PackageServicesView extends StatelessWidget {
  const PackageServicesView({super.key, required this.services});

  final List<PackageService> services;

  /// The panel width from which the services sit in two columns.
  static const double twoColumnWidth = 600;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    Widget card(Widget child) => Container(
      padding: EdgeInsets.all(context.rs(Space.l - 2)),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: Corners.tile,
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: child,
    );
    final main = services.where((s) => s.kind == ServiceKind.service).toList();
    final extra = services.where((s) => s.kind != ServiceKind.service).toList();
    final mainCard = main.isEmpty
        ? null
        : card(
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (i, s) in main.indexed) ...[
                  if (i > 0)
                    Divider(
                      height: context.rs(Space.xl),
                      color: scheme.outlineVariant,
                    ),
                  _ServiceTile(service: s),
                ],
              ],
            ),
          );
    final extraCards = [for (final s in extra) card(_SectionTile(section: s))];
    return LayoutBuilder(
      builder: (context, c) {
        final gap = SizedBox(
          height: context.rs(Space.m),
          width: context.rs(Space.m),
        );
        if (c.maxWidth >= twoColumnWidth && extraCards.isNotEmpty) {
          // Wide: services on the start column, the free services and
          // features stacked on the end column.
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (mainCard != null) ...[Expanded(child: mainCard), gap],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (i, w) in extraCards.indexed) ...[
                      if (i > 0) gap,
                      w,
                    ],
                  ],
                ),
              ),
            ],
          );
        }
        // Phone: the free services and features are one row each (title +
        // count) that opens in place — the page stays within two screens.
        final t = AppLocalizations.of(context);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ?mainCard,
            for (final s in extra) ...[
              gap,
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: context.rs(Space.l - 2),
                  vertical: context.rs(Space.xxs),
                ),
                decoration: BoxDecoration(
                  color: scheme.surface,
                  borderRadius: Corners.tile,
                  border: Border.all(color: scheme.outlineVariant),
                ),
                child: CollapsibleSection(
                  title: s.title,
                  meta: s.items.isEmpty ? null : t.specsRowCount(s.items.length),
                  child: CondensedRows(
                    items: s.items,
                    limit: s.items.length,
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

final class _ServiceTile extends StatelessWidget {
  const _ServiceTile({required this.service});

  final PackageService service;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      container: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.only(top: context.rs(2)),
            child: HjGlyphIcon(
              HjGlyph.shieldCheck,
              size: IconSizes.s,
              color: scheme.primary,
            ),
          ),
          SizedBox(width: context.rs(Space.s)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  service.title,
                  style: TextStyle(
                    fontSize: context.rf(TypeScale.label),
                    fontWeight: FontWeight.w700,
                    height: 1.45,
                  ),
                ),
                if (service.detail != null)
                  Text(
                    service.detail!,
                    style: TextStyle(
                      fontSize: context.rf(TypeScale.small),
                      height: 1.5,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                if (service.items.isNotEmpty) ...[
                  SizedBox(height: context.rs(Space.s)),
                  FitChips(items: service.items),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

final class _SectionTile extends StatelessWidget {
  const _SectionTile({required this.section});

  final PackageService section;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Row(
            children: [
              HjGlyphIcon(
                section.kind == ServiceKind.free
                    ? HjGlyph.offer
                    : HjGlyph.check,
                size: IconSizes.s,
                color: scheme.primary,
              ),
              SizedBox(width: context.rs(Space.s)),
              Expanded(
                child: Text(
                  section.title,
                  style: TextStyle(
                    fontSize: context.rf(TypeScale.label),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (section.items.isNotEmpty) ...[
          SizedBox(height: context.rs(Space.s)),
          CondensedRows(items: section.items),
        ],
      ],
    );
  }
}
