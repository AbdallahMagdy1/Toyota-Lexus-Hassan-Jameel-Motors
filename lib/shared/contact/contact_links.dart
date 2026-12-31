import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/design/tokens.dart';
import '../../core/utils/bidi.dart';
import '../../core/utils/digits.dart';
import '../../core/utils/responsive.dart';
import '../../l10n/app_localizations.dart';
import '../widgets/copyable_value.dart';
import '../remote/remote_slots.dart' show RemoteContentValues;

/// The unified customer-care line and its WhatsApp (contact screen, FAB).
const String kCareHotline = '920018996';
const String kCareWhatsApp = '966920018996';

/// The care numbers in use: the control panel's `content.contact`
/// (REMOTE_CONFIG_SPEC §3.6) when set, else the constants above.
String careHotline() => RemoteContentValues.hotline(kCareHotline);
String careWhatsApp() => RemoteContentValues.whatsapp(kCareWhatsApp);

/// Opens a URL; injectable so tests can simulate a device that has no
/// phone app (iPad, Wi-Fi tablet) or no WhatsApp.
typedef ContactLauncher = Future<bool> Function(Uri uri, LaunchMode mode);

Future<bool> _defaultLaunch(Uri uri, LaunchMode mode) =>
    launchUrl(uri, mode: mode);

/// Test seam: replaces the launcher for every helper below.
@visibleForTesting
ContactLauncher? debugContactLauncher;

ContactLauncher get _launch => debugContactLauncher ?? _defaultLaunch;

/// The international digits wa.me expects for a Saudi number, whatever
/// form the server sent: «05X…», «5X…», «+966 5X…», «00966…», Arabic-Indic
/// digits. wa.me/05… opens «invalid number»; wa.me/9665… opens the chat.
/// Non-Saudi international numbers («+971…», «0044…») keep their country
/// code; a unified line («920018996») is prefixed with 966.
String whatsappDigits(String raw) {
  var d = latinDigits(raw).replaceAll(RegExp(r'\D'), '');
  if (d.startsWith('00')) d = d.substring(2);
  if (d.startsWith('966')) return d;
  if (d.startsWith('0')) d = d.substring(1);
  // National Saudi forms: mobile 5XXXXXXXX, unified 9200XXXXX, landline.
  if (d.length == 9) return '966$d';
  return d;
}

/// `https://wa.me/<digits>` with an optional prefilled [text] (the car,
/// order or listing the chat is about), so the advisor or seller knows the
/// topic without a "which car?" back-and-forth.
Uri whatsappUri(String raw, {String? text}) {
  final t = (text ?? '').trim();
  return Uri.https(
    'wa.me',
    '/${whatsappDigits(raw)}',
    t.isEmpty ? null : {'text': t},
  );
}

/// `tel:` for [raw] (digits and a leading «+» only).
Uri telUri(String raw) =>
    Uri(scheme: 'tel', path: latinDigits(raw).replaceAll(RegExp(r'[^0-9+]'), ''));

/// Joins the non-empty parts of a WhatsApp prefill with « · ».
String? waTopic(Iterable<String?> parts) {
  final p = [
    for (final s in parts)
      if ((s ?? '').trim().isNotEmpty) s!.trim(),
  ];
  return p.isEmpty ? null : p.join(' · ');
}

/// «مرحبًا، أتواصل بخصوص: أمر العمل 12345 · اللوحة ABC 123» — the prefill
/// for a chat about a workshop job; null when there is nothing to name.
String? jobWhatsAppText(
  AppLocalizations t, {
  String? orderNo,
  String? plate,
  String? car,
}) {
  final topic = waTopic([
    car,
    if ((orderNo ?? '').trim().isNotEmpty) t.waJobOrder(orderNo!.trim()),
    if ((plate ?? '').trim().isNotEmpty) t.waPlate(plate!.trim()),
  ]);
  return topic == null ? null : t.waHelloAbout(topic);
}

/// Opens a WhatsApp chat with [raw], prefilled with [text]. When WhatsApp
/// (or any browser) can't open it, the fallback sheet offers the number to
/// copy instead of the tap doing nothing.
Future<void> openWhatsApp(
  BuildContext context,
  String raw, {
  String? text,
}) async {
  final ok = await _tryLaunch(
    whatsappUri(raw, text: text),
    LaunchMode.externalApplication,
  );
  if (!ok && context.mounted) {
    await showContactFallback(context, number: raw);
  }
}

/// Dials [raw]. On a device that can't place calls (iPad, Wi-Fi tablet,
/// desktop) the fallback sheet offers «نسخ الرقم» and, when [whatsapp] is
/// set (or [raw] itself is a mobile), WhatsApp.
Future<void> callNumber(
  BuildContext context,
  String raw, {
  String? whatsapp,
  String? whatsappText,
}) async {
  final ok = await _tryLaunch(telUri(raw), LaunchMode.platformDefault);
  if (!ok && context.mounted) {
    await showContactFallback(
      context,
      number: raw,
      whatsapp: whatsapp ?? (_isSaudiMobile(raw) ? raw : null),
      whatsappText: whatsappText,
    );
  }
}

bool _isSaudiMobile(String raw) {
  final d = whatsappDigits(raw);
  return d.length == 12 && d.startsWith('9665');
}

Future<bool> _tryLaunch(Uri uri, LaunchMode mode) async {
  try {
    return await _launch(uri, mode);
  } catch (_) {
    return false;
  }
}

/// The sheet shown when a call / chat could not open: the number (LTR),
/// «نسخ الرقم», and WhatsApp when there is one.
Future<void> showContactFallback(
  BuildContext context, {
  required String number,
  String? whatsapp,
  String? whatsappText,
}) {
  return showModalBottomSheet<void>(
    useRootNavigator: true,
    context: context,
    useSafeArea: true,
    showDragHandle: true,
    builder: (sheet) {
      final t = AppLocalizations.of(sheet);
      final scheme = Theme.of(sheet).colorScheme;
      final shown = latinDigits(number).trim();
      return Padding(
        padding: EdgeInsets.fromLTRB(
          sheet.rs(20),
          0,
          sheet.rs(20),
          sheet.rs(20),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                t.contactCantOpenTitle,
                style: TextStyle(
                  fontSize: sheet.rf(TypeScale.title),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            SizedBox(height: sheet.rs(6)),
            Text(
              t.contactCantOpenBody,
              style: TextStyle(
                fontSize: sheet.rf(TypeScale.body),
                color: scheme.onSurfaceVariant,
              ),
            ),
            SizedBox(height: sheet.rs(12)),
            Text(
              ltrIsolate(shown),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: sheet.rf(TypeScale.title),
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(height: sheet.rs(16)),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(TapTarget.min),
              ),
              onPressed: () async {
                await copyToClipboard(sheet, value: shown);
                if (sheet.mounted) Navigator.of(sheet).pop();
              },
              icon: const Icon(Icons.copy_rounded, size: IconSizes.m),
              label: Text(t.contactCopyNumber),
            ),
            if (whatsapp != null) ...[
              SizedBox(height: sheet.rs(8)),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(TapTarget.min),
                ),
                onPressed: () async {
                  Navigator.of(sheet).pop();
                  await _tryLaunch(
                    whatsappUri(whatsapp, text: whatsappText),
                    LaunchMode.externalApplication,
                  );
                },
                child: Text(t.contactWhatsApp),
              ),
            ],
          ],
        ),
      );
    },
  );
}
