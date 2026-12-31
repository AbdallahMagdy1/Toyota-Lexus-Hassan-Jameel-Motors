import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/utils/responsive.dart';
import '../../l10n/app_localizations.dart';
import '../home/presentation/widgets/home_bits.dart';
import 'complaint_submit_sheet.dart';
import 'complaint_tracker_sheet.dart';
import '../../shared/widgets/chat_bubble_icon.dart';
import '../../core/design/tokens.dart';

/// The complaints entry card embedded in the contact screen — the same
/// cycle as the website's contact-page complaints: submit a complaint,
/// then follow it (status + staff replies) in the tracker.
final class ComplaintsSection extends StatelessWidget {
  const ComplaintsSection({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;

    // Mockup Contact: no section title — two single-line rows in one
    // group («قدّم ملاحظة أو شكوى» / «تابع ملاحظاتك السابقة»).
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: softCardDecoration(context, radius: 20),
      child: Column(
        children: [
          _ActionTile(
            icon: HjIcons.chat,
            title: t.cmpSubmitShort,
            onTap: () => showComplaintSubmitSheet(context),
          ),
          // The hairline starts under the text, past the icon tile.
          Divider(
            height: 1,
            indent: context.rs(16) + 40 + context.rs(12),
            endIndent: context.rs(16),
            color: scheme.outlineVariant,
          ),
          _ActionTile(
            icon: Icons.format_list_bulleted_rounded,
            title: t.cmpTrackShort,
            onTap: () => showComplaintTrackerSheet(context),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 240.ms);
  }
}

final class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: context.rs(16),
              vertical: context.rs(10),
            ),
            child: Row(
              children: [
                // The Contact rows' soft icon tile (40 pt, 12 radius).
                Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHighest,
                    borderRadius: Corners.control,
                  ),
                  child: HjIcon(icon, size: 20, color: scheme.onSurface),
                ),
                SizedBox(width: context.rs(12)),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: context.rf(TypeScale.body),
                      height: 1.4,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                SizedBox(width: context.rs(6)),
                Icon(
                  // Auto-mirrors in RTL — no manual flip.
                  Icons.chevron_right_rounded,
                  size: IconSizes.m,
                  color: scheme.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
