import 'package:flutter/material.dart' show Theme;
import 'package:flutter/widgets.dart';

/// THE app's line-icon map: the Tabler glyphs (tabler.io/icons, MIT
/// licence, © Paweł Kuna) the boards draw — Store, Protection, Tint, Parts,
/// AS_Hub, Main, Account — embedded as their SVG path data, so no icon font
/// or package is needed. Replaces the Material shields / spanners / cogs
/// that read as generic or cartoonish next to the boards.
///
/// Every glyph is the 24×24 Tabler artwork copied verbatim from the boards
/// and stroked like them: 1.75 stroke, round caps and joins, no fill.
///
/// Use [HjGlyphIcon] (behaves like [Icon]) or pass an [HjGlyph] to any
/// `Object` icon slot that renders through `iconGlyph()`.
enum HjGlyph {
  /// Protection packages («الحماية»): Tabler `shield-check`.
  shieldCheck([
    'M11.46 20.846a12 12 0 0 1 -7.96 -14.846a12 12 0 0 0 8.5 -3a12 12 0 0 0 8.5 3a12 12 0 0 1 -.09 7.06',
    'M15 19l2 2l4 -4',
  ]),

  /// Front film / PPF («حماية PPF»): Tabler `shield-half`.
  shieldHalf([
    'M12 3a12 12 0 0 0 8.5 3a12 12 0 0 1 -8.5 15a12 12 0 0 1 -8.5 -15a12 12 0 0 0 8.5 -3',
    'M12 3v18',
  ]),

  /// Window tint («التظليل»): Tabler `sun-low`.
  tint([
    'M8 12a4 4 0 1 0 8 0a4 4 0 1 0 -8 0',
    'M4 12h.01',
    'M12 4v.01',
    'M20 12h.01',
    'M12 20v.01',
    'M6.31 6.31l-.01 -.01',
    'M17.71 6.31l-.01 -.01',
    'M17.7 17.7l.01 .01',
    'M6.3 17.7l.01 .01',
  ]),

  /// Maintenance («الصيانة», packages): Tabler `tool`.
  tool([
    'M7 10h3v-3l-3.5 -3.5a6 6 0 0 1 8 8l6 6a2 2 0 0 1 -3 3l-6 -6a6 6 0 0 1 -8 -8l3.5 3.5',
  ]),

  /// Spare parts («قطع الغيار»): Tabler `nut`.
  parts([
    'M19 6.84a2.007 2.007 0 0 1 1 1.754v6.555c0 .728 -.394 1.4 -1.03 1.753l-6 3.844a1.995 1.995 0 0 1 -1.94 0l-6 -3.844a2.006 2.006 0 0 1 -1.03 -1.752v-6.557c0 -.728 .394 -1.399 1.03 -1.753l6 -3.582a2.049 2.049 0 0 1 2 0l6 3.582h-.03',
    'M9 12a3 3 0 1 0 6 0a3 3 0 1 0 -6 0',
  ]),

  /// Book an appointment: Tabler `calendar-event`-style (boards' «احجز»).
  calendar([
    'M4 7a2 2 0 0 1 2 -2h12a2 2 0 0 1 2 2v12a2 2 0 0 1 -2 2h-12a2 2 0 0 1 -2 -2v-12',
    'M16 3v4',
    'M8 3v4',
    'M4 11h16',
    'M11 15h1',
    'M12 15v3',
  ]),

  /// Online store / showroom: Tabler `building-store`.
  store([
    'M3 21l18 0',
    'M3 7v1a3 3 0 0 0 6 0v-1m0 1a3 3 0 0 0 6 0v-1m0 1a3 3 0 0 0 6 0v-1h-18l2 -4h14l2 4',
    'M5 21l0 -10.15',
    'M19 21l0 -10.15',
    'M9 21v-4a2 2 0 0 1 2 -2h2a2 2 0 0 1 2 2v4',
  ]),

  /// Finance («التمويل»): Tabler `building-bank`.
  bank([
    'M3 21l18 0',
    'M3 10l18 0',
    'M5 6l7 -3l7 3',
    'M4 10l0 11',
    'M20 10l0 11',
    'M8 14l0 3',
    'M12 14l0 3',
    'M16 14l0 3',
  ]),

  /// Offers («العروض»): Tabler `discount`.
  offer([
    'M9 15l6 -6',
    'M9 9.5a.5 .5 0 1 0 1 0a.5 .5 0 1 0 -1 0',
    'M14 14.5a.5 .5 0 1 0 1 0a.5 .5 0 1 0 -1 0',
    'M3 12a9 9 0 1 0 18 0a9 9 0 1 0 -18 0',
  ]),

  /// Price tag (used cars «بيع سيارتك»): Tabler `tag`.
  tag([
    'M6.5 7.5a1 1 0 1 0 2 0a1 1 0 1 0 -2 0',
    'M3 6v5.172a2 2 0 0 0 .586 1.414l7.71 7.71a2.41 2.41 0 0 0 3.408 0l5.592 -5.592a2.41 2.41 0 0 0 0 -3.408l-7.71 -7.71a2 2 0 0 0 -1.414 -.586h-5.172a3 3 0 0 0 -3 3',
  ]),

  /// Usage profiles (USAGE_SPEC §1 emblems): Tabler glyphs.
  tempSun([
    'M4 13.5a4 4 0 1 0 4 0v-8.5a2 2 0 1 0 -4 0v8.5',
    'M4 9h4',
    'M13 16a4 4 0 1 0 0 -8a4.07 4.07 0 0 0 -1 .124',
    'M13 3v1',
    'M21 12h1',
    'M13 20v1',
    'M19.4 5.6l-.7 .7',
    'M18.7 17.7l.7 .7',
  ]),
  droplet([
    'M7.502 19.423c2.602 2.105 6.395 2.105 8.996 0c2.602 -2.105 3.262 -5.708 1.566 -8.546l-4.89 -7.26c-.42 -.625 -1.287 -.803 -1.936 -.397a1.376 1.376 0 0 0 -.41 .397l-4.893 7.26c-1.695 2.838 -1.035 6.441 1.567 8.546',
  ]),
  leaf([
    'M5 21c.5 -4.5 2.5 -8 7 -10',
    'M9 18c6.218 0 10.5 -3.288 11 -12v-2h-4.014c-9 0 -11.986 4 -12 9c0 1 0 3 2 5h3z',
  ]),
  parkingCircle([
    'M10 16v-8h3.334c.92 0 1.666 .895 1.666 2s-.746 2 -1.666 2h-3.334',
    'M3 12a9 9 0 1 0 18 0a9 9 0 0 0 -18 0',
  ]),
  tent(['M11 14l4 6h6l-9 -16l-9 16h6l4 -6']),
  helmet([
    'M12 4a9 9 0 0 1 5.656 16h-11.312a9 9 0 0 1 5.656 -16',
    'M20 9h-8.8a1 1 0 0 0 -.968 1.246c.507 2 1.596 3.418 3.268 4.254c2 1 4.333 1.5 7 1.5',
  ]),
  weight([
    'M9 6a3 3 0 1 0 6 0a3 3 0 1 0 -6 0',
    'M6.835 9h10.33a1 1 0 0 1 .984 .821l1.637 9a1 1 0 0 1 -.984 1.179h-13.604a1 1 0 0 1 -.984 -1.179l1.637 -9a1 1 0 0 1 .984 -.821',
  ]),
  route([
    'M3 19a2 2 0 1 0 4 0a2 2 0 0 0 -4 0',
    'M19 7a2 2 0 1 0 0 -4a2 2 0 0 0 0 4z',
    'M11 19h5.5a3.5 3.5 0 0 0 0 -7h-8a3.5 3.5 0 0 1 0 -7h4.5',
  ]),
  rosetteCheck([
    'M5 7.2a2.2 2.2 0 0 1 2.2 -2.2h1a2.2 2.2 0 0 0 1.55 -.64l.7 -.7a2.2 2.2 0 0 1 3.12 0l.7 .7c.412 .41 .97 .64 1.55 .64h1a2.2 2.2 0 0 1 2.2 2.2v1c0 .58 .23 1.138 .64 1.55l.7 .7a2.2 2.2 0 0 1 0 3.12l-.7 .7a2.2 2.2 0 0 0 -.64 1.55v1a2.2 2.2 0 0 1 -2.2 2.2h-1a2.2 2.2 0 0 0 -1.55 .64l-.7 .7a2.2 2.2 0 0 1 -3.12 0l-.7 -.7a2.2 2.2 0 0 0 -1.55 -.64h-1a2.2 2.2 0 0 1 -2.2 -2.2v-1a2.2 2.2 0 0 0 -.64 -1.55l-.7 -.7a2.2 2.2 0 0 1 0 -3.12l.7 -.7a2.2 2.2 0 0 0 .64 -1.55v-1',
    'M9 12l2 2l4 -4',
  ]),

  /// A car (service notifications, «سياراتي», no-photo slots): Tabler `car`.
  car([
    'M5 17m-2 0a2 2 0 1 0 4 0a2 2 0 1 0 -4 0',
    'M17 17m-2 0a2 2 0 1 0 4 0a2 2 0 1 0 -4 0',
    'M5 17h-2v-6l2 -5h9l4 5h1a2 2 0 0 1 2 2v4h-2m-4 0h-6m-6 -6h15m-6 0v-5',
  ]),

  /// Used cars («المستعملة»): Tabler `car-garage`.
  usedCars([
    'M5 20a2 2 0 1 0 4 0a2 2 0 0 0 -4 0',
    'M15 20a2 2 0 1 0 4 0a2 2 0 0 0 -4 0',
    'M5 20h-2v-6l2 -5h9l4 5h1a2 2 0 0 1 2 2v4h-2m-4 0h-6m-6 -6h15m-6 0v-5',
    'M3 6l9 -4l9 4',
  ]),

  /// Requests / orders («طلباتي», tracking): Tabler `clipboard-list`.
  orders([
    'M9 5h-2a2 2 0 0 0 -2 2v12a2 2 0 0 0 2 2h10a2 2 0 0 0 2 -2v-12a2 2 0 0 0 -2 -2h-2',
    'M9 5a2 2 0 0 1 2 -2h2a2 2 0 0 1 2 2a2 2 0 0 1 -2 2h-2a2 2 0 0 1 -2 -2',
    'M9 12l.01 0',
    'M13 12l2 0',
    'M9 16l.01 0',
    'M13 16l2 0',
  ]),

  /// A document (finance requests, terms): Tabler `file-text`.
  document([
    'M14 3v4a1 1 0 0 0 1 1h4',
    'M17 21h-10a2 2 0 0 1 -2 -2v-14a2 2 0 0 1 2 -2h7l5 5v11a2 2 0 0 1 -2 2',
    'M9 9l1 0',
    'M9 13l6 0',
    'M9 17l6 0',
  ]),

  /// Favourites: Tabler `heart`.
  heart([
    'M19.5 12.572l-7.5 7.428l-7.5 -7.428a5 5 0 1 1 7.5 -6.566a5 5 0 1 1 7.5 6.572',
  ]),

  /// News: Tabler `news`.
  news([
    'M16 6h3a1 1 0 0 1 1 1v11a2 2 0 0 1 -4 0v-13a1 1 0 0 0 -1 -1h-10a1 1 0 0 0 -1 1v12a3 3 0 0 0 3 3h11',
    'M8 8l4 0',
    'M8 12l4 0',
    'M8 16l4 0',
  ]),

  /// Contact us: Tabler `message-circle`.
  contact([
    'M3 20l1.3 -3.9c-2.324 -3.437 -1.426 -7.872 2.1 -10.374c3.526 -2.501 8.59 -2.296 11.845 .48c3.255 2.777 3.695 7.266 1.029 10.501c-2.666 3.235 -7.615 4.215 -11.574 2.293l-4.7 1',
  ]),

  /// Search: Tabler `search`.
  search(['M3 10a7 7 0 1 0 14 0a7 7 0 1 0 -14 0', 'M21 21l-6 -6']),

  /// All categories: Tabler `layout-grid`.
  grid([
    'M4 5a1 1 0 0 1 1 -1h4a1 1 0 0 1 1 1v4a1 1 0 0 1 -1 1h-4a1 1 0 0 1 -1 -1l0 -4',
    'M14 5a1 1 0 0 1 1 -1h4a1 1 0 0 1 1 1v4a1 1 0 0 1 -1 1h-4a1 1 0 0 1 -1 -1l0 -4',
    'M4 15a1 1 0 0 1 1 -1h4a1 1 0 0 1 1 1v4a1 1 0 0 1 -1 1h-4a1 1 0 0 1 -1 -1l0 -4',
    'M14 15a1 1 0 0 1 1 -1h4a1 1 0 0 1 1 1v4a1 1 0 0 1 -1 1h-4a1 1 0 0 1 -1 -1l0 -4',
  ]),

  /// Parts category «الإكسسوارات»: Tabler `puzzle`.
  accessories([
    'M4 7h3a1 1 0 0 0 1 -1v-1a2 2 0 0 1 4 0v1a1 1 0 0 0 1 1h3a1 1 0 0 1 1 1v3a1 1 0 0 0 1 1h1a2 2 0 0 1 0 4h-1a1 1 0 0 0 -1 1v3a1 1 0 0 1 -1 1h-3a1 1 0 0 1 -1 -1v-1a2 2 0 0 0 -4 0v1a1 1 0 0 1 -1 1h-3a1 1 0 0 1 -1 -1v-3a1 1 0 0 1 1 -1h1a2 2 0 0 0 0 -4h-1a1 1 0 0 1 -1 -1v-3a1 1 0 0 1 1 -1',
  ]),

  /// Parts category «الإضاءة والإلكترونيات»: Tabler `bulb`.
  lighting([
    'M3 12h1m8 -9v1m8 8h1m-15.4 -6.4l.7 .7m12.1 -.7l-.7 .7',
    'M9 16a5 5 0 1 1 6 0a3.5 3.5 0 0 0 -1 3a2 2 0 0 1 -4 0a3.5 3.5 0 0 0 -1 -3',
    'M9.7 17l4.6 0',
  ]),

  /// Parts category «السوائل وزيوت التشحيم»: Tabler `droplet`.
  fluids([
    'M7.502 19.423c2.602 2.105 6.395 2.105 8.996 0c2.602 -2.105 3.262 -5.708 1.566 -8.546l-4.89 -7.26c-.42 -.625 -1.287 -.803 -1.936 -.397a1.376 1.376 0 0 0 -.41 .397l-4.893 7.26c-1.695 2.838 -1.035 6.441 1.567 8.546',
  ]),

  /// Parts category «قطع المحرك»: Tabler `engine`.
  engine([
    'M3 10v6',
    'M12 5v3',
    'M10 5h4',
    'M5 13h-2',
    'M6 10h2l2 -2h3.382a1 1 0 0 1 .894 .553l1.448 2.894a1 1 0 0 0 .894 .553h1.382v-2h2a1 1 0 0 1 1 1v6a1 1 0 0 1 -1 1h-2v-2h-3v2a1 1 0 0 1 -1 1h-3.465a1 1 0 0 1 -.832 -.445l-1.703 -2.555h-2v-6',
  ]),

  /// Car specs «المقاعد»: Tabler `armchair`.
  armchair([
    'M5 11a2 2 0 0 1 2 2v2h10v-2a2 2 0 1 1 4 0v4a2 2 0 0 1 -2 2h-14a2 2 0 0 1 -2 -2v-4a2 2 0 0 1 2 -2z',
    'M5 11v-5a3 3 0 0 1 3 -3h8a3 3 0 0 1 3 3v5',
    'M6 19v2',
    'M18 19v2',
  ]),

  /// Car specs «العزم»: Tabler `gauge`.
  gauge([
    'M3 12a9 9 0 1 0 18 0a9 9 0 1 0 -18 0',
    'M11 12a1 1 0 1 0 2 0a1 1 0 1 0 -2 0',
    'M13.41 10.59l2.59 -2.59',
    'M7 12a5 5 0 0 1 5 -5',
  ]),

  /// Car specs «الوقود»: Tabler `gas-station`.
  gasStation([
    'M14 11h1a2 2 0 0 1 2 2v3a1.5 1.5 0 0 0 3 0v-7l-3 -3',
    'M4 20v-14a2 2 0 0 1 2 -2h6a2 2 0 0 1 2 2v14',
    'M3 20l12 0',
    'M18 7v1a1 1 0 0 0 1 1h1',
    'M4 11l10 0',
  ]),

  /// Parts category «ناقل الحركة»: Tabler `manual-gearbox`.
  gearbox([
    'M3 6a2 2 0 1 0 4 0a2 2 0 1 0 -4 0',
    'M10 6a2 2 0 1 0 4 0a2 2 0 1 0 -4 0',
    'M17 6a2 2 0 1 0 4 0a2 2 0 1 0 -4 0',
    'M3 18a2 2 0 1 0 4 0a2 2 0 1 0 -4 0',
    'M10 18a2 2 0 1 0 4 0a2 2 0 1 0 -4 0',
    'M5 8l0 8',
    'M12 8l0 8',
    'M19 8v2a2 2 0 0 1 -2 2h-12',
  ]),

  /// Parts category «التبريد والتسخين»: Tabler `temperature`.
  temperature(['M10 13.5a4 4 0 1 0 4 0v-8.5a2 2 0 0 0 -4 0v8.5', 'M10 9l4 0']),

  /// Parts category «الجسم والعادم»: Tabler `car-door`-style body panel.
  body([
    'M13 14h2',
    'M19 10h-16',
    'M6.7 3.45l-3.7 5.55v3.08a1 1 0 0 0 .85 1a6 6 0 0 1 5.15 5.92v1a1 1 0 0 0 1 1h8a1 1 0 0 0 1 -1v-16a1 1 0 0 0 -1 -1h-10.46a1 1 0 0 0 -.84 .45',
  ]),

  /// Parts category «التعليق والتوجيه»: Tabler `steering-wheel`.
  steering([
    'M3 12a9 9 0 1 0 18 0a9 9 0 1 0 -18 0',
    'M10 12a2 2 0 1 0 4 0a2 2 0 1 0 -4 0',
    'M12 14l0 7',
    'M10 12l-6.75 -2',
    'M14 12l6.75 -2',
  ]),

  /// Parts category «الفرامل»: Tabler `wheel`.
  brakes([
    'M3 12a9 9 0 1 0 18 0a9 9 0 1 0 -18 0',
    'M9 12a3 3 0 1 0 6 0a3 3 0 1 0 -6 0',
    'M3 12h6',
    'M15 12h6',
    'M13.6 9.4l3.4 -4.8',
    'M10.4 14.6l-3.4 4.8',
    'M7 4.6l3.4 4.8',
    'M13.6 14.6l3.4 4.8',
  ]),

  /// Parts «الفلاتر»: Tabler `filter`.
  filter([
    'M4 4h16v2.172a2 2 0 0 1 -.586 1.414l-4.414 4.414v7l-6 2v-8.5l-4.48 -4.928a2 2 0 0 1 -.52 -1.345v-2.227z',
  ]),

  /// Parts «البطاريات»: Tabler `battery-charging`.
  battery([
    'M16 7h1a2 2 0 0 1 2 2v.5a.5 .5 0 0 0 .5 .5a.5 .5 0 0 1 .5 .5v3a.5 .5 0 0 1 -.5 .5a.5 .5 0 0 0 -.5 .5v.5a2 2 0 0 1 -2 2h-2',
    'M8 7h-2a2 2 0 0 0 -2 2v6a2 2 0 0 0 2 2h1',
    'M12 8l-2 4h3l-2 4',
  ]),

  /// Parts «الكهرباء»: Tabler `bolt`.
  bolt(['M13 3l0 7l6 0l-8 11l0 -7l-6 0l8 -11']),

  /// Missing photo stand-in («صورة الموديل غير متوفرة»): Tabler `camera`.
  camera([
    'M5 7h1a2 2 0 0 0 2 -2a1 1 0 0 1 1 -1h6a1 1 0 0 1 1 1a2 2 0 0 0 2 2h1a2 2 0 0 1 2 2v9a2 2 0 0 1 -2 2h-14a2 2 0 0 1 -2 -2v-9a2 2 0 0 1 2 -2',
    'M9 13a3 3 0 1 0 6 0a3 3 0 0 0 -6 0',
  ]),

  /// Verified / success: Tabler `check`.
  check(['M5 12l5 5l10 -10']),

  /// Safety recall / warning: Tabler `alert-triangle`.
  alertTriangle([
    'M12 9v4',
    'M10.363 3.591l-8.106 13.534a1.914 1.914 0 0 0 1.636 2.871h16.214a1.914 1.914 0 0 0 1.636 -2.87l-8.106 -13.536a1.914 1.914 0 0 0 -3.274 0',
    'M12 16h.01',
  ]);

  const HjGlyph(this.paths);

  /// The glyph's SVG `d` strings, in the 24-unit viewBox.
  final List<String> paths;

  static final Map<HjGlyph, Path> _cache = {};

  /// The glyph as one Flutter [Path] (24-unit viewBox), parsed once.
  Path get path => _cache.putIfAbsent(this, () {
    final p = Path();
    for (final d in paths) {
      p.addPath(parseSvgPath(d), Offset.zero);
    }
    return p;
  });
}

/// Draws an [HjGlyph] like an [Icon]: [size] and [color] default from the
/// ambient [IconTheme]; decorative unless [semanticLabel] is set. Tabler
/// glyphs are not mirrored in RTL (none of the mapped ones is directional).
final class HjGlyphIcon extends StatelessWidget {
  const HjGlyphIcon(
    this.glyph, {
    super.key,
    this.size,
    this.color,
    this.semanticLabel,
  });

  final HjGlyph glyph;
  final double? size;
  final Color? color;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final theme = IconTheme.of(context);
    final s = size ?? theme.size ?? 24;
    var c = color ?? theme.color ?? Theme.of(context).colorScheme.onSurface;
    final opacity = theme.opacity ?? 1;
    if (color == null && opacity != 1) {
      c = c.withValues(alpha: c.a * opacity);
    }
    final art = SizedBox.square(
      dimension: s,
      child: CustomPaint(painter: HjGlyphPainter(glyph, c)),
    );
    final label = semanticLabel;
    return label == null
        ? ExcludeSemantics(child: art)
        : Semantics(
            label: label,
            child: ExcludeSemantics(child: art),
          );
  }
}

/// Paints an [HjGlyph] centred in any box (public so tests can inspect it).
final class HjGlyphPainter extends CustomPainter {
  const HjGlyphPainter(this.glyph, this.color);

  final HjGlyph glyph;
  final Color color;

  static const double viewBox = 24;

  /// The boards' Tabler stroke (`stroke-width="1.75"`).
  static const double stroke = 1.75;

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.shortestSide / viewBox;
    canvas
      ..save()
      ..translate(
        (size.width - viewBox * k) / 2,
        (size.height - viewBox * k) / 2,
      )
      ..scale(k)
      ..drawPath(
        glyph.path,
        Paint()
          ..color = color
          ..isAntiAlias = true
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(covariant HjGlyphPainter old) =>
      old.glyph != glyph || old.color != color;
}

/// A minimal SVG path-data parser (M L H V C S Q T A Z, absolute and
/// relative) — enough for any Tabler glyph. Public for the icon tests.
Path parseSvgPath(String d) {
  final tokens = RegExp(
    r'[MmLlHhVvCcSsQqTtAaZz]|[-+]?(?:\d+\.?\d*|\.\d+)(?:[eE][-+]?\d+)?',
  ).allMatches(d).map((m) => m.group(0)!).toList();
  final p = Path();
  var i = 0;
  var cmd = '';
  var cur = Offset.zero, start = Offset.zero;
  Offset? lastCtrl; // for S / T reflection
  var lastCmd = '';

  bool isCmd(String t) => RegExp(r'^[A-Za-z]$').hasMatch(t);
  double n() => double.parse(tokens[i++]);

  while (i < tokens.length) {
    if (isCmd(tokens[i])) {
      cmd = tokens[i++];
    } else if (cmd == 'M') {
      cmd = 'L'; // implicit lineto after a moveto
    } else if (cmd == 'm') {
      cmd = 'l';
    }
    final rel = cmd == cmd.toLowerCase();
    Offset pt(double x, double y) => rel ? cur + Offset(x, y) : Offset(x, y);
    switch (cmd.toUpperCase()) {
      case 'M':
        cur = pt(n(), n());
        start = cur;
        p.moveTo(cur.dx, cur.dy);
        lastCtrl = null;
      case 'L':
        cur = pt(n(), n());
        p.lineTo(cur.dx, cur.dy);
        lastCtrl = null;
      case 'H':
        final x = n();
        cur = Offset(rel ? cur.dx + x : x, cur.dy);
        p.lineTo(cur.dx, cur.dy);
        lastCtrl = null;
      case 'V':
        final y = n();
        cur = Offset(cur.dx, rel ? cur.dy + y : y);
        p.lineTo(cur.dx, cur.dy);
        lastCtrl = null;
      case 'C':
        final c1 = pt(n(), n()), c2 = pt(n(), n()), e = pt(n(), n());
        p.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, e.dx, e.dy);
        lastCtrl = c2;
        cur = e;
      case 'S':
        final c1 = 'CcSs'.contains(lastCmd) && lastCtrl != null
            ? cur * 2 - lastCtrl
            : cur;
        final c2 = pt(n(), n()), e = pt(n(), n());
        p.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, e.dx, e.dy);
        lastCtrl = c2;
        cur = e;
      case 'Q':
        final c = pt(n(), n()), e = pt(n(), n());
        p.quadraticBezierTo(c.dx, c.dy, e.dx, e.dy);
        lastCtrl = c;
        cur = e;
      case 'T':
        final c = 'QqTt'.contains(lastCmd) && lastCtrl != null
            ? cur * 2 - lastCtrl
            : cur;
        final e = pt(n(), n());
        p.quadraticBezierTo(c.dx, c.dy, e.dx, e.dy);
        lastCtrl = c;
        cur = e;
      case 'A':
        final rx = n(), ry = n(), rot = n();
        final large = n() != 0, sweep = n() != 0;
        final e = pt(n(), n());
        p.arcToPoint(
          e,
          radius: Radius.elliptical(rx, ry),
          rotation: rot,
          largeArc: large,
          clockwise: sweep,
        );
        cur = e;
        lastCtrl = null;
      case 'Z':
        p.close();
        cur = start;
        lastCtrl = null;
        // Stray numbers after a close are invalid SVG: drop them.
        while (i < tokens.length && !isCmd(tokens[i])) {
          i++;
        }
      default:
        i++; // unknown token: skip
    }
    lastCmd = cmd;
  }
  return p;
}
