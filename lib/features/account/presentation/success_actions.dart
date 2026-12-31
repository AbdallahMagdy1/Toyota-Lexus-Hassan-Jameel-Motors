import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/format/app_dates.dart';
import '../../../core/design/tokens.dart';

/// Success-screen actions (mockup BookingDone / ServicePaid): a white
/// grouped list of icon rows — add to calendar, directions, invoice, etc.
final class SuccessAction {
  const SuccessAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.chevron = true,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  /// Navigation rows end in a chevron; plain actions (BookingDone «أضف إلى
  /// التقويم») don't.
  final bool chevron;
}

/// The grouped list itself: 52px rows, 24px muted icon, hairline dividers.
final class SuccessActionGroup extends StatelessWidget {
  const SuccessActionGroup({super.key, required this.actions});

  final List<SuccessAction> actions;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (actions.isEmpty) return const SizedBox.shrink();
    return Material(
      color: scheme.surface,
      borderRadius: Corners.card,
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (final (i, a) in actions.indexed) ...[
            if (i > 0)
              Divider(
                height: 1,
                indent: 16,
                endIndent: 16,
                color: scheme.outlineVariant,
              ),
            Semantics(
              button: true,
              child: InkWell(
                onTap: a.onTap,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 52),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        Icon(a.icon, size: IconSizes.l, color: scheme.onSurfaceVariant),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            a.label,
                            style: const TextStyle(fontSize: TypeScale.bodyLarge),
                          ),
                        ),
                        if (a.chevron)
                          Icon(Icons.chevron_right_rounded,
                              size: IconSizes.m, color: scheme.onSurfaceVariant),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// «الثلاثاء 20 أكتوبر» — a weekday + day + month line with Western
/// digits, as the boards write dates (intl's `ar` emits Arabic-Indic ones).
String dayMonthLabel(DateTime d, String lang) =>
    formatDate(d, DatePatterns.weekdayDayMonth, lang);

/// An RFC 5545 calendar file for one appointment: UTC times, escaped text,
/// lines folded at 75 octets, CRLF endings, and a reminder an hour before.
/// iOS Calendar, Google Calendar and Outlook all import it — no sign-in, no
/// calendar permission.
@visibleForTesting
String buildIcs({
  required String uid,
  required String title,
  required DateTime start,
  required Duration duration,
  String? location,
  String? details,
  DateTime? stamp,
}) {
  String two(int v) => v.toString().padLeft(2, '0');
  String utc(DateTime d) {
    final u = d.toUtc();
    return '${u.year}${two(u.month)}${two(u.day)}T'
        '${two(u.hour)}${two(u.minute)}${two(u.second)}Z';
  }

  String esc(String v) => v
      .replaceAll('\\', '\\\\')
      .replaceAll(';', '\\;')
      .replaceAll(',', '\\,')
      .replaceAll(RegExp(r'\r?\n'), '\\n');

  // Fold at 75 octets (UTF-8), never inside a character.
  String fold(String line) {
    final out = StringBuffer();
    var octets = 0;
    for (final r in line.runes) {
      final ch = String.fromCharCode(r);
      final n = utf8.encode(ch).length;
      if (octets + n > 75) {
        out.write('\r\n ');
        octets = 1;
      }
      out.write(ch);
      octets += n;
    }
    return out.toString();
  }

  final lines = [
    'BEGIN:VCALENDAR',
    'VERSION:2.0',
    'PRODID:-//Hassan Jameel//App//AR',
    'CALSCALE:GREGORIAN',
    'METHOD:PUBLISH',
    'BEGIN:VEVENT',
    'UID:${esc(uid)}',
    'DTSTAMP:${utc(stamp ?? DateTime.now())}',
    'DTSTART:${utc(start)}',
    'DTEND:${utc(start.add(duration))}',
    'SUMMARY:${esc(title)}',
    if ((location ?? '').trim().isNotEmpty) 'LOCATION:${esc(location!.trim())}',
    if ((details ?? '').trim().isNotEmpty)
      'DESCRIPTION:${esc(details!.trim())}',
    'BEGIN:VALARM',
    'ACTION:DISPLAY',
    'DESCRIPTION:${esc(title)}',
    'TRIGGER:-PT1H',
    'END:VALARM',
    'END:VEVENT',
    'END:VCALENDAR',
  ];
  return '${lines.map(fold).join('\r\n')}\r\n';
}

/// The calendar web template — the fallback when no app takes the .ics.
@visibleForTesting
Uri calendarWebUri({
  required String title,
  required DateTime start,
  required Duration duration,
  String? location,
  String? details,
}) {
  String fmt(DateTime d) {
    final u = d.toUtc();
    String two(int v) => v.toString().padLeft(2, '0');
    return '${u.year}${two(u.month)}${two(u.day)}T'
        '${two(u.hour)}${two(u.minute)}00Z';
  }

  return Uri.https('calendar.google.com', '/calendar/render', {
    'action': 'TEMPLATE',
    'text': title,
    'dates': '${fmt(start)}/${fmt(start.add(duration))}',
    if ((location ?? '').isNotEmpty) 'location': location!,
    if ((details ?? '').isNotEmpty) 'details': details!,
  });
}

/// Adds the appointment to the phone's calendar: an .ics file handed to
/// the share sheet (iOS → Calendar, Android → the calendar app), so it
/// works without a Google sign-in. Only when the sheet can't open is the
/// calendar web template used. [origin] anchors the iPad popover (the
/// tapped row). Returns false when nothing could open it.
Future<bool> addToCalendar({
  required String title,
  required DateTime start,
  Duration duration = const Duration(hours: 2),
  String? location,
  String? details,
  Rect? origin,
}) async {
  final ics = buildIcs(
    uid: '${start.toUtc().millisecondsSinceEpoch}-${title.hashCode}@hj.app',
    title: title,
    start: start,
    duration: duration,
    location: location,
    details: details,
  );
  try {
    final r = await SharePlus.instance.share(ShareParams(
      files: [
        XFile.fromData(
          Uint8List.fromList(utf8.encode(ics)),
          mimeType: 'text/calendar',
          name: 'appointment.ics',
        ),
      ],
      fileNameOverrides: const ['appointment.ics'],
      sharePositionOrigin: origin,
    ));
    if (r.status != ShareResultStatus.unavailable) return true;
  } catch (_) {
    // No share sheet: the web template below.
  }
  return launchUrl(
    calendarWebUri(
      title: title,
      start: start,
      duration: duration,
      location: location,
      details: details,
    ),
    mode: LaunchMode.externalApplication,
  );
}

/// Directions to a branch in the platform maps app: Apple Maps on iOS,
/// Google Maps elsewhere. Coordinates when the branch has them (a text
/// search can land on the wrong place); else [query] — the dealer, branch
/// and city in the user's language.
Future<bool> openDirections(String query, {double? lat, double? lng}) =>
    launchUrl(
      directionsUri(query, lat: lat, lng: lng, platform: defaultTargetPlatform),
      mode: LaunchMode.externalApplication,
    );

@visibleForTesting
Uri directionsUri(
  String query, {
  double? lat,
  double? lng,
  required TargetPlatform platform,
}) {
  final dest = lat != null && lng != null ? '$lat,$lng' : query;
  if (platform == TargetPlatform.iOS || platform == TargetPlatform.macOS) {
    return Uri.https('maps.apple.com', '/', {'daddr': dest, 'dirflg': 'd'});
  }
  return Uri.https('www.google.com', '/maps/dir/', {
    'api': '1',
    'destination': dest,
  });
}
