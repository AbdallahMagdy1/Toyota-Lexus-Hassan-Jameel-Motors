import 'package:flutter/material.dart';

import '../../core/design/tokens.dart';
import '../../core/utils/responsive.dart';
import '../../l10n/app_localizations.dart';
import 'contact_links.dart';
import '../../core/theme/app_palette.dart';
import '../layout/text_lines.dart'
    show ButtonText, TextLines, WordSafeText;

/// «تحتاج مساعدة بخصوص هذا الطلب؟» under an order, booking, job card or
/// finance request: WhatsApp with the reference already written, or a call
/// to customer care — doubt peaks there, and people used to call blind.
final class NeedHelpLink extends StatelessWidget {
  const NeedHelpLink({super.key, required this.topic});

  /// What the chat is about: «طلب التمويل 4471», «أمر العمل JobOrd-12».
  final String topic;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    // Large text: the question is a sentence — a full-width help row (icon,
    // words wrapping at spaces, chevron), not a pill button that wraps.
    if (context.largeText) {
      final link = AppPalette.of(context).link;
      return Semantics(
        button: true,
        child: InkWell(
          borderRadius: Corners.control,
          onTap: () => _open(context),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: TapTarget.min),
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: context.rs(6)),
              child: Row(
                children: [
                  Icon(Icons.support_agent_outlined,
                      size: IconSizes.m, color: link),
                  SizedBox(width: context.rs(8)),
                  Expanded(
                    child: WordSafeText(
                      t.helpWithThis,
                      style: TextStyle(
                        fontSize: context.rf(TypeScale.label),
                        fontWeight: FontWeight.w700,
                        color: link,
                      ),
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded,
                      size: IconSizes.m, color: link),
                ],
              ),
            ),
          ),
        ),
      );
    }
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: TextButton.icon(
        style: TextButton.styleFrom(
          minimumSize: const Size(TapTarget.min, TapTarget.min),
          padding: EdgeInsets.symmetric(horizontal: context.rs(4)),
          foregroundColor: AppPalette.of(context).link,
        ),
        onPressed: () => _open(context),
        icon: const Icon(Icons.support_agent_outlined, size: IconSizes.m),
        label: ButtonText(
          t.helpWithThis,
          style: TextStyle(
            fontSize: context.rf(TypeScale.label),
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  Future<void> _open(BuildContext context) => showModalBottomSheet<void>(
    useRootNavigator: true,
    context: context,
    useSafeArea: true,
    showDragHandle: true,
    builder: (sheet) {
      final t = AppLocalizations.of(sheet);
      final text = t.helpWaAbout(topic);
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: sheet.rs(20)),
            child: Text(
              topic,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: sheet.rf(TypeScale.body),
                color: Theme.of(sheet).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          ListTile(
            minTileHeight: TapTarget.min + 8,
            leading: const Icon(Icons.chat_outlined, size: IconSizes.l),
            title: Text(t.contactWhatsApp),
            onTap: () {
              Navigator.of(sheet).pop();
              openWhatsApp(context, careWhatsApp(), text: text);
            },
          ),
          ListTile(
            minTileHeight: TapTarget.min + 8,
            leading: const Icon(Icons.phone_outlined, size: IconSizes.l),
            title: Text(t.helpCallCare),
            onTap: () {
              Navigator.of(sheet).pop();
              callNumber(
                context,
                careHotline(),
                whatsapp: careWhatsApp(),
                whatsappText: text,
              );
            },
          ),
          SizedBox(height: sheet.rs(8)),
        ],
      );
    },
  );
}
