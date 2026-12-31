import 'package:flutter/material.dart';

import '../../../core/design/tokens.dart';
import '../../../core/utils/responsive.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/copyable_value.dart';
import '../../protection/domain/protection_models.dart';

/// Board AS_BookDone «رقم الحجز R-20417»: the reservation number the
/// booking POST returned (BookingResultDto.bookingId), centred and
/// copyable. Nothing when the server sent none.
final class BookingRefLine extends StatelessWidget {
  const BookingRefLine({super.key, this.bookingId});

  final String? bookingId;

  @override
  Widget build(BuildContext context) {
    final id = (bookingId ?? '').trim();
    if (id.isEmpty) return const SizedBox.shrink();
    final t = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: Space.s),
      child: Center(
        child: CopyableValue(
          label: t.cpyBookingRef,
          value: id,
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}

/// The booked branch's address under «فرع · خدمة · سيارة»
/// (MaintenanceBranchDto.address); nothing when the dashboard left it
/// empty. Owner rule: never the branch's hours.
final class BranchFactsLines extends StatelessWidget {
  const BranchFactsLines({super.key, this.branch});

  final MaintBranch? branch;

  static bool hasAny(MaintBranch? b) =>
      b != null && b.addressText.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final b = branch;
    if (!hasAny(b)) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    final style = TextStyle(
      fontSize: context.rf(TypeScale.small),
      height: 1.5,
      color: scheme.onSurfaceVariant,
    );
    return Padding(
      padding: const EdgeInsets.only(top: Space.s),
      child: Column(
        children: [
          Text(b!.addressText, textAlign: TextAlign.center, style: style),
        ],
      ),
    );
  }
}
