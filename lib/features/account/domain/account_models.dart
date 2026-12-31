import 'package:equatable/equatable.dart';

import 'order_status.dart';
import 'vehicle_recall.dart';

export 'order_status.dart';

String? _s(dynamic v) => v?.toString();
int? _i(dynamic v) => v is num ? v.toInt() : int.tryParse('$v');
double? _d(dynamic v) => v is num ? v.toDouble() : double.tryParse('$v');
DateTime? _dt(dynamic v) => v == null ? null : DateTime.tryParse('$v');

/// One car in the user's garage (ERP cars + user-added cars, unified).
final class GarageCar extends Equatable {
  const GarageCar({
    this.guid,
    this.alias,
    this.fetchType,
    this.vin,
    this.brandAr,
    this.brandEn,
    this.groupAr,
    this.groupEn,
    this.modelAr,
    this.modelEn,
    this.plateAr,
    this.plateEn,
    this.modelCode,
    this.year,
    this.type,
    this.productGroupId,
    this.maintenanceLastDate,
    this.meterReading,
    this.image,
    this.nextPmKm,
    this.remainingKm,
    this.inWorkshop = false,
    this.readyAt,
    this.colorAr,
    this.colorEn,
    this.warrantyUntil,
    this.recalls,
  });

  /// Planned (FeatureFlags.recalls): the car's recalls when the garage row
  /// carries a `recalls` array; null = not sent (the app asks the per-VIN
  /// endpoint instead).
  final List<VehicleRecall>? recalls;

  /// Planned: the factory-warranty end date (iPad_Home «حتى 2028 /
  /// الضمان»). Absent until the garage rows carry `warrantyUntil`; the
  /// card then shows the model year instead.
  final DateTime? warrantyUntil;

  /// Planned per-car status (FeatureFlags.garageCarStatus) for MyCars /
  /// CarHub: the due service, a car in the workshop and its ready time,
  /// and the colour («فضي معدني»). Absent until the garage rows carry them.
  final int? nextPmKm;
  final int? remainingKm;
  final bool inWorkshop;
  final DateTime? readyAt;
  final String? colorAr;
  final String? colorEn;

  String color(String lang) =>
      ((lang == 'ar' ? colorAr : colorEn) ?? colorEn ?? colorAr ?? '').trim();

  final String? guid;
  final String? alias;
  final String? fetchType; // Purchase (ERP) | user (added)
  final String? vin;
  final String? brandAr;
  final String? brandEn;
  final String? groupAr;
  final String? groupEn;
  final String? modelAr;
  final String? modelEn;
  final String? plateAr;
  final String? plateEn;
  final String? modelCode;
  final String? year;
  final String? type;
  final String? productGroupId;
  final DateTime? maintenanceLastDate;
  final int? meterReading;
  final String? image;

  String brand(String lang) =>
      (lang == 'ar' ? brandAr : brandEn) ?? brandEn ?? brandAr ?? '';
  String model(String lang) =>
      (lang == 'ar' ? modelAr : modelEn) ?? modelEn ?? modelAr ?? '';
  String plate(String lang) =>
      (lang == 'ar' ? plateAr : plateEn) ?? plateEn ?? plateAr ?? '';

  /// Display name: alias if the user named the car, else brand + model.
  String displayName(String lang) {
    final a = (alias ?? '').trim();
    if (a.isNotEmpty) return a;
    return _brandModel(lang);
  }

  /// Brand + model, without repeating the brand when the model text already
  /// starts with it (ERP rows like «Toyota Crown Majesta» → not
  /// «Toyota Toyota Crown Majesta»).
  String _brandModel(String lang) {
    final b = brand(lang).trim();
    final m = model(lang).trim();
    if (b.isEmpty) return m;
    if (m.toLowerCase().startsWith(b.toLowerCase())) return m;
    return '$b $m'.trim();
  }

  /// True when the user gave the car a nickname (App_UserCar_SetAlias).
  bool get hasAlias => (alias ?? '').trim().isNotEmpty;

  /// The car's model + year («كامري 2024», «ES 2024»), never the nickname:
  /// the group name, else brand + model.
  String modelYear(String lang) {
    final g = ((lang == 'ar' ? groupAr : groupEn) ?? '').trim();
    final m = g.isNotEmpty ? g : _brandModel(lang);
    return [m, year ?? ''].where((x) => x.trim().isNotEmpty).join(' ');
  }

  /// Primary title on every surface showing the user's car: the nickname
  /// when set, else [modelYear]. [aliasOverride] lets an open screen show a
  /// rename before the garage refreshes.
  String carTitle(String lang, {String? aliasOverride}) {
    final a = (aliasOverride ?? alias ?? '').trim();
    return a.isNotEmpty ? a : modelYear(lang);
  }

  /// Secondary line under [carTitle]: [modelYear] when a nickname is the
  /// title, else null (the title already is model + year).
  String? carSubtitle(String lang, {String? aliasOverride}) {
    final a = (aliasOverride ?? alias ?? '').trim();
    return a.isNotEmpty ? modelYear(lang) : null;
  }

  /// One-line form for compact rows / summaries: «نيمو · كامري 2024», or
  /// [modelYear] when no nickname is set.
  String carLine(String lang) =>
      [carTitle(lang), ?carSubtitle(lang)].join(' · ');

  /// Plate shown partially, like the boards: the last two characters hidden
  /// («ABC 1287» → «ABC 12••»); a plate the API already masked is kept.
  String maskedPlate(String lang) => maskPlate(plate(lang));

  /// '1' Toyota / '2' Lexus — matches the app brand switch.
  String? get brandDbId {
    final b = (brandEn ?? '').toLowerCase();
    if (b.contains('toyota')) return '1';
    if (b.contains('lexus')) return '2';
    return null;
  }

  factory GarageCar.fromJson(Map<String, dynamic> j) => GarageCar(
    guid: _s(j['guid']),
    alias: _s(j['alias']),
    fetchType: _s(j['fetchType']),
    vin: _s(j['vin']),
    brandAr: _s(j['brandAr']),
    brandEn: _s(j['brandEn']),
    groupAr: _s(j['groupAr']),
    groupEn: _s(j['groupEn']),
    modelAr: _s(j['modelAr']),
    modelEn: _s(j['modelEn']),
    plateAr: _s(j['plateAr']),
    plateEn: _s(j['plateEn']),
    modelCode: _s(j['modelCode']),
    year: _s(j['year']),
    type: _s(j['type']),
    productGroupId: _s(j['productGroupId']),
    maintenanceLastDate: _dt(j['maintenanceLastDate']),
    meterReading: _i(j['meterReading']),
    image: _s(j['image']),
    nextPmKm: _i(j['nextPmKm']),
    remainingKm: _i(j['remainingKm']),
    inWorkshop: j['inWorkshop'] == true,
    readyAt: _dt(j['readyAt']),
    colorAr: _s(j['colorAr']),
    colorEn: _s(j['colorEn']),
    warrantyUntil: _dt(j['warrantyUntil']),
    recalls: recallsOnGarageRow(j),
  );

  @override
  List<Object?> get props => [vin, guid];
}

/// App_Vehicle_NextPM — the backend-computed next maintenance.
/// Status: ok | overdue | needs_reading | no_mapping.
final class NextPm extends Equatable {
  const NextPm({
    this.status,
    this.basis,
    this.lastPmkm,
    this.lastPmDate,
    this.lastServiceOdometer,
    this.lastServiceBranchAr,
    this.lastServiceBranchEn,
    this.prevPmkm,
    this.nextPmkm,
    this.nextServiceNameAr,
    this.nextServiceNameEn,
    this.currentOdometer,
    this.odometerSource,
    this.odometerDate,
    this.branchReading,
    this.branchReadingDate,
    this.remainingKM,
  });

  /// ok | overdue | needs_reading | no_mapping | past_plan.
  final String? status;

  /// How the next step was chosen (27_App_PmSchedule): last_service |
  /// odometer — the customer's choice when it can be applied.
  final String? basis;

  /// The last periodic service done with us: its step (km), the visit
  /// date, the odometer at that visit and the branch.
  final int? lastPmkm;
  final DateTime? lastPmDate;
  final int? lastServiceOdometer;
  final String? lastServiceBranchAr;
  final String? lastServiceBranchEn;

  /// Where the progress towards [nextPmkm] starts (the last service, or
  /// the plan step below the next one when worked out from the odometer).
  final int? prevPmkm;
  final int? nextPmkm;
  final String? nextServiceNameAr;
  final String? nextServiceNameEn;
  final int? currentOdometer;
  final String? odometerSource; // branch | customer
  final DateTime? odometerDate;

  /// The newest reading the workshop recorded — a customer reading can't
  /// go below it.
  final int? branchReading;
  final DateTime? branchReadingDate;
  final int? remainingKM;

  bool get pastPlan => status == 'past_plan';

  /// The next step needs an odometer reading first.
  bool get needsReading => status == 'needs_reading';

  String nextServiceName(String lang) =>
      (lang == 'ar' ? nextServiceNameAr : nextServiceNameEn) ??
      nextServiceNameEn ??
      nextServiceNameAr ??
      '';

  String lastServiceBranch(String lang) =>
      ((lang == 'ar' ? lastServiceBranchAr : lastServiceBranchEn) ??
              lastServiceBranchEn ??
              lastServiceBranchAr ??
              '')
          .trim();

  /// 0–1 from [prevPmkm] (older servers: [lastPmkm]) to [nextPmkm] at the
  /// current odometer; 1 when overdue, null when it can't be told.
  double? get progress {
    final next = nextPmkm, left = remainingKM;
    if (next == null || left == null) return null;
    if (left < 0) return 1;
    final from = prevPmkm ?? lastPmkm;
    if (from == null || next <= from) return null;
    return (1 - left / (next - from)).clamp(0.0, 1.0);
  }

  factory NextPm.fromJson(Map<String, dynamic> j) => NextPm(
    status: _s(j['status']),
    basis: _s(j['basis']),
    lastPmkm: _i(j['lastPmkm']),
    lastPmDate: _dt(j['lastPmDate']),
    lastServiceOdometer: _i(j['lastServiceOdometer']),
    lastServiceBranchAr: _s(j['lastServiceBranchAr']),
    lastServiceBranchEn: _s(j['lastServiceBranchEn']),
    prevPmkm: _i(j['prevPmkm']),
    nextPmkm: _i(j['nextPmkm']),
    nextServiceNameAr: _s(j['nextServiceNameAr']),
    nextServiceNameEn: _s(j['nextServiceNameEn']),
    currentOdometer: _i(j['currentOdometer']),
    odometerSource: _s(j['odometerSource']),
    odometerDate: _dt(j['odometerDate']),
    branchReading: _i(j['branchReading']),
    branchReadingDate: _dt(j['branchReadingDate']),
    remainingKM: _i(j['remainingKM']),
  );

  @override
  List<Object?> get props => [
    status,
    basis,
    lastPmkm,
    prevPmkm,
    nextPmkm,
    currentOdometer,
    remainingKM,
  ];
}

/// One previous maintenance visit with us (App_Vehicle_ServiceHistory):
/// a closed work order on the car — «سجل الصيانة».
final class ServiceVisit extends Equatable {
  const ServiceVisit({
    this.orderId,
    this.guid,
    this.dateIn,
    this.dateOut,
    this.serviceNameAr,
    this.serviceNameEn,
    this.pmKm,
    this.descriptionAr,
    this.descriptionEn,
    this.branchAr,
    this.branchEn,
    this.odometer,
    this.grandTotal,
  });

  final String? orderId;

  /// Opens the visit's job card (line items + invoice).
  final String? guid;
  final DateTime? dateIn;
  final DateTime? dateOut;
  final String? serviceNameAr;
  final String? serviceNameEn;

  /// The periodic step (km) when the visit was a periodic service.
  final int? pmKm;
  final String? descriptionAr;
  final String? descriptionEn;
  final String? branchAr;
  final String? branchEn;
  final int? odometer;
  final double? grandTotal;

  DateTime? get date => dateOut ?? dateIn;

  static String _pick(String lang, String? ar, String? en) =>
      ((lang == 'ar' ? ar : en) ?? en ?? ar ?? '').trim();

  String serviceName(String lang) => _pick(lang, serviceNameAr, serviceNameEn);
  String description(String lang) => _pick(lang, descriptionAr, descriptionEn);
  String branch(String lang) => _pick(lang, branchAr, branchEn);

  factory ServiceVisit.fromJson(Map<String, dynamic> j) => ServiceVisit(
    orderId: _s(j['orderId']),
    guid: _s(j['guid']),
    dateIn: _dt(j['dateIn']),
    dateOut: _dt(j['dateOut']),
    serviceNameAr: _s(j['serviceNameAr']),
    serviceNameEn: _s(j['serviceNameEn']),
    pmKm: _i(j['pmKm']),
    descriptionAr: _s(j['descriptionAr']),
    descriptionEn: _s(j['descriptionEn']),
    branchAr: _s(j['branchAr']),
    branchEn: _s(j['branchEn']),
    odometer: _i(j['odometer']),
    grandTotal: _d(j['grandTotal']),
  );

  @override
  List<Object?> get props => [orderId, guid];
}

/// Live work order (App_User_ActiveWorkOrders row). ERP stages verified on
/// real data: Open → InProcess → Under Test → Ready to Release →
/// SentForPayment (→ Closed | Canceled).
final class WorkOrder extends Equatable {
  const WorkOrder({
    this.orderId,
    this.guid,
    this.status,
    this.dateIn,
    this.vin,
    this.plateNo,
    this.descriptionAr,
    this.descriptionEn,
    this.grandTotal,
    this.remaining,
    this.paymentStatus,
    this.urlPayment,
    this.sadadNumber,
    this.defectIn,
    this.meterReading,
    this.paidAmount,
    this.isPaid = false,
  });

  /// Paid online, not yet released (36_App_WorkOrderPaid; same rule as the
  /// job-card sheet's CheckJobCartStatus). The server then already reports
  /// «Ready to Release» with nothing remaining; the live surfaces end.
  final bool isPaid;

  /// What the customer reported at reception (FleetMaintenanceOrder.DefectIn,
  /// App_User_ActiveWorkOrders) — shown back as «ما أبلغت عنه».
  final String? defectIn;

  /// The odometer the reception recorded for this visit (NewKilometers).
  final int? meterReading;

  /// What has been paid on the job order so far (PaidAmount).
  final double? paidAmount;

  final String? orderId;
  final String? guid;
  final String? status;
  final DateTime? dateIn;
  final String? vin;
  final String? plateNo;
  final String? descriptionAr;
  final String? descriptionEn;
  final double? grandTotal;
  final double? remaining;
  final String? paymentStatus;
  final String? urlPayment;
  final String? sadadNumber;

  static const stages = [
    'Open',
    'InProcess',
    'Under Test',
    'Ready to Release',
    'SentForPayment',
  ];

  /// [status] in the shared ERP vocabulary (order_status.dart
  /// kWorkOrderStatuses), compared case-, space-, '_' and '-'-insensitively:
  /// the proc's `IN (...)` filter is collation-insensitive, so
  /// «sentforpayment» or «Ready To Release » reach the app as active rows.
  OrderPhase get phase => parseOrderStatus(kWorkOrderStatuses, status);

  /// Whether [status] is one the app knows. An unknown status keeps the bar
  /// at its start but is worded «قيد المعالجة» — never a concrete stage it
  /// may not be in.
  bool get stageKnown => phase is! OrderUnknown;

  /// 0-based index in the five-segment stage bar (unknown → 0; see
  /// [stageKnown]).
  int get stageIndex => trackIndexOf(kWorkOrderTrack, phase);

  /// The bill is known: Ready to Release or SentForPayment.
  bool get readyToPay => phase is OrderReady || phase is OrderAwaitingPayment;

  /// Payment is allowed ONLY once the ERP moves the order to
  /// SentForPayment — before that the pay button renders disabled.
  bool get payable => phase is OrderAwaitingPayment;

  /// What is still owed: [remaining] when the ERP sent it, else
  /// [grandTotal]. Null when neither is a positive amount (never invented;
  /// a remaining of 0 is not replaced by the total).
  double? get amountDue {
    final r = remaining;
    if (r != null) return r > 0 ? r : null;
    final g = grandTotal;
    return g != null && g > 0 ? g : null;
  }

  String description(String lang) =>
      (lang == 'ar' ? descriptionAr : descriptionEn) ??
      descriptionEn ??
      descriptionAr ??
      '';

  factory WorkOrder.fromJson(Map<String, dynamic> j) => WorkOrder(
    orderId: _s(j['orderId']),
    guid: _s(j['guid']),
    status: _s(j['status']),
    dateIn: _dt(j['dateIn']),
    vin: _s(j['vin']),
    plateNo: _s(j['plateNo']),
    descriptionAr: _s(j['descriptionAr']),
    descriptionEn: _s(j['descriptionEn']),
    grandTotal: _d(j['grandTotal']),
    remaining: _d(j['remaining']),
    paymentStatus: _s(j['paymentStatus']),
    urlPayment: _s(j['urlPayment']),
    sadadNumber: _s(j['sadadNumber']),
    defectIn: _s(j['defectIn']),
    meterReading: _i(j['meterReading']),
    paidAmount: _d(j['paidAmount']),
    isPaid: j['isPaid'] == true,
  );

  /// The reported concern, trimmed; empty when the reception left none.
  String get reportedConcern => (defectIn ?? '').trim();

  // Everything the pay block shows: a new amount, GUID or Sadad number
  // with the same status must still repaint the home.
  @override
  List<Object?> get props => [
    orderId,
    guid,
    status,
    grandTotal,
    remaining,
    paidAmount,
    isPaid,
    paymentStatus,
    urlPayment,
    sadadNumber,
  ];
}

final class UpcomingBooking extends Equatable {
  const UpcomingBooking({
    this.descriptionAr,
    this.descriptionEn,
    this.receptionId,
    this.orderdate,
    this.ordertime,
    this.price,
    this.guid,
    this.orderStatusId,
    this.chassis,
    this.branchAr,
    this.branchEn,
  });

  /// Planned: the booking's branch («فرع الخبر», Reschedule_Done). Absent
  /// until the bookings rows carry `branchAr` / `branchEn`.
  final String? branchAr;
  final String? branchEn;

  String branch(String lang) =>
      ((lang == 'ar' ? branchAr : branchEn) ?? branchAr ?? branchEn ?? '')
          .trim();

  final String? descriptionAr;
  final String? descriptionEn;
  final String? receptionId;
  final DateTime? orderdate;
  final String? ordertime;
  final double? price;
  final String? guid;
  final String? orderStatusId;
  final String? chassis;

  String description(String lang) =>
      (lang == 'ar' ? descriptionAr : descriptionEn) ??
      descriptionEn ??
      descriptionAr ??
      '';

  factory UpcomingBooking.fromJson(Map<String, dynamic> j) => UpcomingBooking(
    descriptionAr: _s(j['descriptionAr']),
    descriptionEn: _s(j['descriptionEn']),
    receptionId: _s(j['receptionId']),
    orderdate: _dt(j['orderdate']),
    ordertime: _s(j['ordertime']),
    price: _d(j['price']),
    guid: _s(j['guid']),
    orderStatusId: _s(j['orderStatusId']),
    chassis: _s(j['chassis']),
    branchAr: _s(j['branchAr']),
    branchEn: _s(j['branchEn']),
  );

  @override
  List<Object?> get props => [guid, receptionId];
}

final class UserOrder extends Equatable {
  const UserOrder({
    this.cartId,
    this.statusAr,
    this.statusEn,
    this.total,
    this.createdAt,
    this.urlPayment,
    this.sadadNumber,
  });

  final int? cartId;
  final String? statusAr;
  final String? statusEn;
  final double? total;
  final DateTime? createdAt;
  final String? urlPayment;
  final String? sadadNumber;

  String status(String lang) =>
      (lang == 'ar' ? statusAr : statusEn) ?? statusEn ?? statusAr ?? '';

  factory UserOrder.fromJson(Map<String, dynamic> j) => UserOrder(
    cartId: _i(j['cartId']),
    statusAr: _s(j['statusAr']),
    statusEn: _s(j['statusEn']),
    total: _d(j['total']),
    createdAt: _dt(j['createdAt']),
    urlPayment: _s(j['urlPayment']),
    sadadNumber: _s(j['sadadNumber']),
  );

  @override
  List<Object?> get props => [cartId];
}

final class OrderTrackingStep extends Equatable {
  const OrderTrackingStep({
    this.descriptionAr,
    this.descriptionEn,
    this.createdAt,
  });

  final String? descriptionAr;
  final String? descriptionEn;
  final DateTime? createdAt;

  String description(String lang) =>
      (lang == 'ar' ? descriptionAr : descriptionEn) ??
      descriptionEn ??
      descriptionAr ??
      '';

  factory OrderTrackingStep.fromJson(Map<String, dynamic> j) =>
      OrderTrackingStep(
        descriptionAr: _s(j['descriptionAr']),
        descriptionEn: _s(j['descriptionEn']),
        createdAt: _dt(j['createdAt']),
      );

  @override
  List<Object?> get props => [descriptionAr, createdAt];
}

/// One row of "Active Journeys" — backend pre-sorts by the urgency ladder.
final class Journey extends Equatable {
  const Journey({
    required this.kind,
    this.priority = 9,
    this.titleAr,
    this.titleEn,
    this.status,
    this.reference,
    this.date,
    this.needsAction = false,
    this.payload,
  });

  final String kind; // workorder | booking | order | finance
  final int priority;
  final String? titleAr;
  final String? titleEn;
  final String? status;
  final String? reference;
  final DateTime? date;
  final bool needsAction;
  final Map<String, dynamic>? payload;

  String title(String lang) =>
      (lang == 'ar' ? titleAr : titleEn) ?? titleEn ?? titleAr ?? '';

  factory Journey.fromJson(Map<String, dynamic> j) => Journey(
    kind: _s(j['kind']) ?? '',
    priority: _i(j['priority']) ?? 9,
    titleAr: _s(j['titleAr']),
    titleEn: _s(j['titleEn']),
    status: _s(j['status']),
    reference: _s(j['reference']),
    date: _dt(j['date']),
    needsAction: j['needsAction'] == true,
    payload: j['payload'] is Map<String, dynamic>
        ? j['payload'] as Map<String, dynamic>
        : null,
  );

  @override
  List<Object?> get props => [kind, reference, status];
}

/// Planned `lastInvoice` on home-state (FeatureFlags.homeLastInvoice):
/// «آخر فاتورة · صيانة 40,000 · 12 أغسطس · ⃀ 745»; opens the job card.
final class LastInvoice extends Equatable {
  const LastInvoice({
    required this.jobOrderGuid,
    this.titleAr,
    this.titleEn,
    this.date,
    this.amount,
  });

  static LastInvoice? fromJson(Object? j) {
    if (j is! Map<String, dynamic>) return null;
    final guid = _s(j['jobOrderGuid'])?.trim() ?? '';
    final amount = _d(j['amount']);
    if (guid.isEmpty || amount == null || amount <= 0) return null;
    return LastInvoice(
      jobOrderGuid: guid,
      titleAr: _s(j['titleAr']),
      titleEn: _s(j['titleEn']),
      date: _dt(j['date']),
      amount: amount,
    );
  }

  final String jobOrderGuid;
  final String? titleAr;
  final String? titleEn;
  final DateTime? date;
  final double? amount;

  String title(String lang) =>
      ((lang == 'ar' ? titleAr : titleEn) ?? titleEn ?? titleAr ?? '').trim();

  @override
  List<Object?> get props => [jobOrderGuid, titleAr, date, amount];
}

/// GET /api/app/account/home-state — the whole registered home.
final class HomeState extends Equatable {
  const HomeState({
    this.cardKind = 'addCar',
    this.workOrder,
    this.workOrders = const [],
    this.booking,
    this.car,
    this.nextPm,
    this.garage = const [],
    this.journeys = const [],
    this.activeOrdersCount,
    this.lastInvoice,
    this.serviceBranchAr,
    this.serviceBranchEn,
  });

  /// Planned (FeatureFlags.homeTileDetails): the branch the customer's next
  /// service goes to («فرع الخبر» under «احجز صيانة»).
  final String? serviceBranchAr;
  final String? serviceBranchEn;

  String serviceBranch(String lang) =>
      ((lang == 'ar' ? serviceBranchAr : serviceBranchEn) ??
              serviceBranchEn ??
              serviceBranchAr ??
              '')
          .trim();

  /// Planned (FeatureFlags.homeLastInvoice): the latest paid job-card
  /// invoice for the iPad «آخر فاتورة» card.
  final LastInvoice? lastInvoice;

  /// Planned (FeatureFlags.ordersBadge): the «طلباتي» tab badge — open
  /// orders across maintenance, parts, protection and car purchases.
  final int? activeOrdersCount;

  final String cardKind; // workorder | booking | car | addCar
  final WorkOrder? workOrder;

  /// Every car in the workshop (planned `workOrders` array). Empty when the
  /// backend sends only the single [workOrder].
  final List<WorkOrder> workOrders;
  final UpcomingBooking? booking;
  final GarageCar? car;
  final NextPm? nextPm;
  final List<GarageCar> garage;
  final List<Journey> journeys;

  /// The car the home-screen widgets show when NO order is live: the
  /// active car, else the first garage car. Garage code only — an order is
  /// always shown with its own car (OrderPresentation.car), never this.
  GarageCar? get widgetCar => car ?? (garage.isEmpty ? null : garage.first);

  factory HomeState.fromJson(Map<String, dynamic> j) {
    List<T> parse<T>(dynamic node, T Function(Map<String, dynamic>) f) =>
        (node as List<dynamic>? ?? [])
            .whereType<Map<String, dynamic>>()
            .map(f)
            .toList();
    Map<String, dynamic>? m(dynamic v) => v is Map<String, dynamic> ? v : null;
    return HomeState(
      cardKind: _s(j['cardKind']) ?? 'addCar',
      workOrder: m(j['workOrder']) == null
          ? null
          : WorkOrder.fromJson(m(j['workOrder'])!),
      workOrders: parse(j['workOrders'], WorkOrder.fromJson),
      booking: m(j['booking']) == null
          ? null
          : UpcomingBooking.fromJson(m(j['booking'])!),
      car: m(j['car']) == null ? null : GarageCar.fromJson(m(j['car'])!),
      nextPm: m(j['nextPm']) == null ? null : NextPm.fromJson(m(j['nextPm'])!),
      garage: parse(j['garage'], GarageCar.fromJson),
      journeys: parse(j['journeys'], Journey.fromJson),
      activeOrdersCount: _i(j['activeOrdersCount']),
      lastInvoice: LastInvoice.fromJson(j['lastInvoice']),
      serviceBranchAr: _s(j['serviceBranchAr']),
      serviceBranchEn: _s(j['serviceBranchEn']),
    );
  }

  @override
  List<Object?> get props => [
    cardKind,
    workOrder,
    workOrders,
    booking,
    car,
    nextPm,
    garage,
    journeys,
    activeOrdersCount,
    lastInvoice,
  ];
}

/// One tracked order across the three cycles (maintenance reservation /
/// protection & shading / parts orders) — App_Orders_TrackingSnapshot.
/// One tracked order. For `kind == 'maintenance'` this is the MERGED SERVICE
/// JOURNEY: the booking (Rsrv-…), the reception (Rec-…) and the workshop job
/// order (JobOrd-…) as one row across seven stages, so a single visit reads
/// as one progressing card instead of three unrelated ones.
final class TrackedOrder extends Equatable {
  const TrackedOrder({
    required this.kind,
    this.refNo,
    this.guid,
    this.reservationNo,
    this.receptionNo,
    this.jobOrderNo,
    this.jobOrderGuid,
    this.titleAr,
    this.titleEn,
    this.statusAr,
    this.statusEn,
    this.stageIndex = 0,
    this.stageCount = 1,
    this.isTerminal = false,
    this.isCanceled = false,
    this.needsAgreement = false,
    this.agreementUrl,
    this.needsEvaluation = false,
    this.evaluationGuid,
    this.needsPayment = false,
    this.total,
    this.sadadNumber,
    this.paymentUrl,
    this.plateNo,
    this.orderDate,
    this.etaDate,
    this.dateOut,
    this.vin,
  });

  /// The car the order is for (TrackedOrderRow.Vin) — only used to find
  /// it in the customer's own garage ([carIn]); never shown raw.
  final String? vin;

  /// The garage car with this order's VIN, else its plate, or null (none
  /// sent / not in the garage — e.g. a parts order, or a car since
  /// removed). Never another car of the customer's.
  GarageCar? carIn(List<GarageCar> garage) =>
      garageCarForOrder(garage, vin, plateNo);

  /// Listed under «الحالية»: not finished, or finished on the server's
  /// ladder while its payment is still due (an unpaid order is never
  /// «مكتمل»). A canceled order is never kept active for a payment.
  bool get listedActive => !isTerminal || (needsPayment && !isCanceled);

  final String kind; // maintenance | protection | order
  final String? refNo;
  final String? guid;

  /// The document chain behind a maintenance journey (any may be null).
  final String? reservationNo;
  final String? receptionNo;
  final String? jobOrderNo;

  /// Key for the job-card payment sheet. The workshop cycle is paid there
  /// (full amount / Tabby / Tamara / Sadad), not through a payment link —
  /// the ERP never fills url_payment on a job order.
  final String? jobOrderGuid;

  final String? titleAr;
  final String? titleEn;
  final String? statusAr;
  final String? statusEn;
  final int stageIndex;
  final int stageCount;
  final bool isTerminal;
  final bool isCanceled;

  /// The repair agreement is waiting on the customer — [agreementUrl] is the
  /// same short link the reception SMS carries.
  final bool needsAgreement;
  final String? agreementUrl;

  /// The car is delivered but the post-service rating is still open. The
  /// guid is the job card's — the same one the website's
  /// /ServiceEvaluation/{guid} link uses.
  final bool needsEvaluation;
  final String? evaluationGuid;

  final bool needsPayment;
  final double? total;
  final String? sadadNumber;
  final String? paymentUrl;
  final String? plateNo;
  final DateTime? orderDate;
  final DateTime? etaDate;
  final DateTime? dateOut;

  bool get isJourney => kind == 'maintenance' && stageCount >= 7;

  String title(String lang) =>
      (lang == 'ar' ? titleAr : titleEn) ?? titleEn ?? titleAr ?? '';
  String status(String lang) =>
      (lang == 'ar' ? statusAr : statusEn) ?? statusEn ?? statusAr ?? '';

  factory TrackedOrder.fromJson(Map<String, dynamic> j) => TrackedOrder(
    kind: _s(j['kind']) ?? '',
    refNo: _s(j['refNo']),
    guid: _s(j['guid']),
    reservationNo: _s(j['reservationNo']),
    receptionNo: _s(j['receptionNo']),
    jobOrderNo: _s(j['jobOrderNo']),
    jobOrderGuid: _s(j['jobOrderGuid']),
    titleAr: _s(j['titleAr']),
    titleEn: _s(j['titleEn']),
    statusAr: _s(j['statusAr']),
    statusEn: _s(j['statusEn']),
    stageIndex: _i(j['stageIndex']) ?? 0,
    stageCount: _i(j['stageCount']) ?? 1,
    isTerminal: j['isTerminal'] == true,
    isCanceled: j['isCanceled'] == true,
    needsAgreement: j['needsAgreement'] == true,
    agreementUrl: _s(j['agreementUrl']),
    needsEvaluation: j['needsEvaluation'] == true,
    evaluationGuid: _s(j['evaluationGuid']),
    needsPayment: j['needsPayment'] == true,
    total: _d(j['total']),
    sadadNumber: _s(j['sadadNumber']),
    paymentUrl: _s(j['paymentUrl']),
    plateNo: _s(j['plateNo']),
    orderDate: _dt(j['orderDate']),
    etaDate: _dt(j['etaDate']),
    dateOut: _dt(j['dateOut']),
    vin: _s(j['vin']),
  );

  @override
  List<Object?> get props => [
    kind,
    refNo,
    statusAr,
    statusEn,
    stageIndex,
    needsAgreement,
    needsEvaluation,
  ];
}

/// [plate] shown partially, like the boards: the last two characters
/// hidden («ABC 1287» → «ABC 12••»); short or already-masked plates are
/// kept. For plates an order row carries raw (WorkOrder / TrackedOrder).
String maskPlate(String? plate) {
  final p = (plate ?? '').trim();
  if (p.length <= 4 || p.contains('•')) return p;
  return '${p.substring(0, p.length - 2)}••';
}

/// The car a work order is for: the garage car with the order's VIN, else
/// the one with the order's plate (letters/digits only, case-insensitive).
/// Null when neither matches — callers must then not show another car's name.
GarageCar? garageCarForOrder(
  List<GarageCar> garage,
  String? vin,
  String? plateNo,
) {
  final byVin = garageCarForVin(garage, vin);
  if (byVin != null) return byVin;
  String norm(String? x) => (x ?? '').toUpperCase().replaceAll(
    RegExp(r'[^0-9A-Z\u0621-\u064A\u0660-\u0669]'),
    '',
  );
  final p = norm(plateNo);
  if (p.isEmpty) return null;
  for (final c in garage) {
    if (norm(c.plateEn) == p || norm(c.plateAr) == p) return c;
  }
  return null;
}

/// The car in [garage] whose VIN equals [vin] (trimmed, case-insensitive);
/// null when [vin] is blank or no car matches.
GarageCar? garageCarForVin(List<GarageCar> garage, String? vin) {
  final v = (vin ?? '').trim().toUpperCase();
  if (v.isEmpty) return null;
  for (final c in garage) {
    if ((c.vin ?? '').trim().toUpperCase() == v) return c;
  }
  return null;
}
