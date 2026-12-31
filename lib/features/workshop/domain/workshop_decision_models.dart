/// Models for the workshop-decision flow (boards TrackSheet / TrackApproved /
/// TrackRejected): the technician proposes an extra item on a live job
/// order and the customer approves or declines it from the app.
///
/// The backend does not serve this yet. The JSON shapes below are the
/// contract documented in docs/integration/workshop_tracking_and_packages.md; the entry
/// point stays behind `FeatureFlags.workshopDecisions` until it ships.
library;

import 'package:equatable/equatable.dart';

String? _s(dynamic v) => v == null ? null : '$v';
double? _d(dynamic v) => v is num ? v.toDouble() : double.tryParse('$v');

String _pick(String lang, String? ar, String? en) =>
    (lang == 'ar' ? ar : en) ?? en ?? ar ?? '';

/// What the customer decided on an extra item.
enum ItemDecision {
  pending,
  approved,
  rejected;

  static ItemDecision parse(dynamic v) => switch ('$v'.toLowerCase()) {
    'approved' || 'approve' => ItemDecision.approved,
    'rejected' || 'reject' || 'declined' => ItemDecision.rejected,
    _ => ItemDecision.pending,
  };

  String get wire => name;
}

/// Progress of a regular (already agreed) work-order line.
enum LineStatus {
  done,
  now,
  pending;

  static LineStatus parse(dynamic v) => switch ('$v'.toLowerCase()) {
    'done' || 'completed' => LineStatus.done,
    'now' || 'inprogress' || 'in_progress' => LineStatus.now,
    _ => LineStatus.pending,
  };
}

/// One agreed line of the job order ("صيانة 45,000 كم · تم · 780").
final class WorkOrderLine extends Equatable {
  const WorkOrderLine({
    required this.id,
    this.nameAr,
    this.nameEn,
    this.status = LineStatus.pending,
    this.amount,
  });

  factory WorkOrderLine.fromJson(Map<String, dynamic> j) => WorkOrderLine(
    id: _s(j['id']) ?? '',
    nameAr: _s(j['nameAr']),
    nameEn: _s(j['nameEn']),
    status: LineStatus.parse(j['status']),
    amount: _d(j['amount']),
  );

  final String id;
  final String? nameAr;
  final String? nameEn;
  final LineStatus status;

  /// VAT-inclusive; null or 0 → free («مجانًا»).
  final double? amount;

  bool get isFree => (amount ?? 0) <= 0;
  String name(String lang) => _pick(lang, nameAr, nameEn);

  @override
  List<Object?> get props => [id, status, amount];
}

/// An extra item the technician proposes ("فحمات الفرامل الأمامية · 320").
final class AdditionalItem extends Equatable {
  const AdditionalItem({
    required this.id,
    this.nameAr,
    this.nameEn,
    this.shortNameAr,
    this.shortNameEn,
    this.proposalAr,
    this.proposalEn,
    this.noteAr,
    this.noteEn,
    this.amount = 0,
    this.photoUrl,
    this.keepsEta = true,
    this.decision = ItemDecision.pending,
  });

  factory AdditionalItem.fromJson(Map<String, dynamic> j) => AdditionalItem(
    id: _s(j['id']) ?? '',
    nameAr: _s(j['nameAr']),
    nameEn: _s(j['nameEn']),
    shortNameAr: _s(j['shortNameAr']),
    shortNameEn: _s(j['shortNameEn']),
    proposalAr: _s(j['proposalAr']),
    proposalEn: _s(j['proposalEn']),
    noteAr: _s(j['noteAr']),
    noteEn: _s(j['noteEn']),
    amount: _d(j['amount']) ?? 0,
    photoUrl: _s(j['photoUrl']),
    keepsEta: j['keepsEta'] != false,
    decision: ItemDecision.parse(j['decision']),
  );

  final String id;
  final String? nameAr;
  final String? nameEn;

  /// Short object name for the result banners ("فحمات الفرامل").
  final String? shortNameAr;
  final String? shortNameEn;

  /// The technician's proposal as a verb phrase ("تغيير فحمات الفرامل
  /// الأمامية") — used in «اقترح الفني …» and «وافقت على …».
  final String? proposalAr;
  final String? proposalEn;

  /// Technician note ("تآكل 85% · صورة من الفني مرفقة").
  final String? noteAr;
  final String? noteEn;

  /// VAT-inclusive price of the item.
  final double amount;
  final String? photoUrl;

  /// True when doing the item does not move the ready time.
  final bool keepsEta;
  final ItemDecision decision;

  String name(String lang) => _pick(lang, nameAr, nameEn);
  String shortName(String lang) {
    final s = _pick(lang, shortNameAr, shortNameEn);
    return s.isEmpty ? name(lang) : s;
  }

  String proposal(String lang) {
    final p = _pick(lang, proposalAr, proposalEn);
    return p.isEmpty ? name(lang) : p;
  }

  String note(String lang) => _pick(lang, noteAr, noteEn);

  AdditionalItem withDecision(ItemDecision d) => AdditionalItem(
    id: id,
    nameAr: nameAr,
    nameEn: nameEn,
    shortNameAr: shortNameAr,
    shortNameEn: shortNameEn,
    proposalAr: proposalAr,
    proposalEn: proposalEn,
    noteAr: noteAr,
    noteEn: noteEn,
    amount: amount,
    photoUrl: photoUrl,
    keepsEta: keepsEta,
    decision: d,
  );

  @override
  List<Object?> get props => [id, amount, decision];
}

/// GET /api/app/jobcard/decisions?guid= — the job order's agreed lines, its
/// extra items and the server-computed totals.
final class WorkshopDecisions extends Equatable {
  const WorkshopDecisions({
    required this.guid,
    this.lines = const [],
    this.items = const [],
    this.totalIfApproved,
    this.totalIfRejected,
    this.amountDue,
    this.vatAmount,
  });

  factory WorkshopDecisions.fromJson(Map<String, dynamic> j) =>
      WorkshopDecisions(
        guid: _s(j['guid']) ?? '',
        lines: [
          for (final l in (j['lines'] as List? ?? const []))
            if (l is Map<String, dynamic>) WorkOrderLine.fromJson(l),
        ],
        items: [
          for (final i in (j['items'] as List? ?? const []))
            if (i is Map<String, dynamic>) AdditionalItem.fromJson(i),
        ],
        totalIfApproved: _d(j['totalIfApproved']),
        totalIfRejected: _d(j['totalIfRejected']),
        amountDue: _d(j['amountDue']),
        vatAmount: _d(j['vatAmount']),
      );

  final String guid;
  final List<WorkOrderLine> lines;
  final List<AdditionalItem> items;

  /// Totals of the whole order (VAT-inclusive) for the FIRST pending item.
  final double? totalIfApproved;
  final double? totalIfRejected;

  /// Current amount due after the decisions so far (VAT-inclusive).
  final double? amountDue;

  /// VAT share of [amountDue] («منها ضريبة القيمة المضافة 15%»).
  final double? vatAmount;

  /// The VAT row's amount: the 15% share of [amountDue] (VAT-inclusive, so
  /// 15/115 of it, rounded to halalas). The label states «15%» of the amount
  /// shown, so it follows the current total after each approve / decline
  /// even when a snapshot's [vatAmount] is still the pre-decision figure.
  /// Falls back to [vatAmount] when the server sends no [amountDue].
  double? get vatDue {
    final due = amountDue;
    if (due == null) return vatAmount;
    return (due * 15 / 115 * 100).roundToDouble() / 100;
  }

  AdditionalItem? get pending {
    for (final i in items) {
      if (i.decision == ItemDecision.pending) return i;
    }
    return null;
  }

  /// Agreed lines followed by the decided extra items (the result states'
  /// «بنود أمر العمل» list).
  int get lineCount =>
      lines.length +
      items.where((i) => i.decision == ItemDecision.approved).length;

  @override
  List<Object?> get props => [
    guid,
    lines,
    items,
    totalIfApproved,
    totalIfRejected,
    amountDue,
    vatAmount,
  ];
}
