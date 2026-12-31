import '../../../shared/data/car_signals.dart';
import '../../home/domain/home_models.dart';
import 'vehicle_models.dart';

/// What a model page offers, decided from data the app already has (the
/// model, its trims and the home feed's online stock) so the price block,
/// the trim chips, the availability lines and the sticky bar never
/// contradict each other:
///  * [buyOnline] — an online unit matches: its price (the checkout's
///    figure) and «اشترِ الآن» straight into its purchase steps;
///  * otherwise the trim's / model's price when the model shows one, else
///    «السعر عند الطلب» with the quote request.
typedef CarPageOffer = ({
  double? price,
  bool showFrom,
  bool fromModel,
  bool buyOnline,
});

CarPageOffer carPageOffer({
  required SliderVehicle vehicle,
  required List<VehicleTrim> trims,
  required int trimIndex,
  required List<OnlineVehicle> stock,
  required OnlineMatch? match,
}) {
  if (match != null) {
    return (
      price: onlineUnitPrice(match.car),
      showFrom: false,
      fromModel: false,
      buyOnline: true,
    );
  }
  final trim = trims.length < 2
      ? null
      : trims[trimIndex.clamp(0, trims.length - 1)];
  final trimPrice = (trim?.minPrice ?? 0) > 0 ? trim!.minPrice : null;
  final model = (vehicle.minPrice ?? 0) > 0 ? vehicle.minPrice : null;
  return (
    price: !vehicle.showPrice ? null : (trimPrice ?? model),
    showFrom: trimPrice == null,
    fromModel: trimPrice == null,
    buyOnline: false,
  );
}
