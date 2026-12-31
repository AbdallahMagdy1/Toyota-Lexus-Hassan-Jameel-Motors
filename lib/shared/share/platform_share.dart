import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/analytics/funnel_events.dart';
import '../../l10n/app_localizations.dart';

/// Opens the system share sheet (WhatsApp, Messages, Mail, …) with [title]
/// over the page's [url]: messaging apps build their link preview from the
/// URL, mail uses [title] as the subject. iPad anchors the popover on the
/// widget that [context] belongs to (pass the share button's context).
/// Only when the sheet can't open at all is the text copied instead, with
/// a snackbar saying so.
Future<void> shareLink(
  BuildContext context, {
  required String title,
  required String url,
}) {
  FunnelEvents.share(url);
  return shareText(
    context,
    title: title,
    text: title.isEmpty ? url : '$title\n$url',
  );
}

/// The system share sheet with plain [text] (an estimate, a summary); same
/// iPad anchoring and copy-to-clipboard fallback as [shareLink].
Future<void> shareText(
  BuildContext context, {
  required String title,
  required String text,
}) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  final copied = AppLocalizations.of(context).shareCopied;
  final box = context.findRenderObject();
  final origin = box is RenderBox && box.hasSize
      ? box.localToGlobal(Offset.zero) & box.size
      : null;
  try {
    await SharePlus.instance.share(ShareParams(
      text: text,
      subject: title.isEmpty ? null : title,
      title: title.isEmpty ? null : title,
      sharePositionOrigin: origin,
    ));
  } catch (_) {
    await Clipboard.setData(ClipboardData(text: text));
    messenger?.showSnackBar(SnackBar(content: Text(copied)));
  }
}
