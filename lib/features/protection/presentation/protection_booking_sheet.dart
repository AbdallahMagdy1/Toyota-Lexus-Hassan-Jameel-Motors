import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/theme/theme_factory.dart' show kAppFontFamily;

import '../../../core/di/injector.dart';
import '../../../core/network/api_client.dart';
import '../../../core/design/tokens.dart';
import '../../../core/utils/responsive.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/time_pills.dart';
import '../../../shared/navigation/sheet_routes.dart';
import '../../../shared/widgets/app_dropdown.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../../home/presentation/widgets/home_bits.dart';
import '../../settings/bloc/locale_cubit.dart';
import '../../settings/bloc/theme_cubit.dart';
import '../bloc/protection_booking_cubit.dart';
import '../data/protection_repository.dart';
import '../domain/protection_models.dart';
import '../../../shared/motion/check_draw.dart';

/// Booking sheet for a protection package — branch, date, live hour grid and
/// contact details, POSTing the website's ERP booking flow. Caller must have
/// verified the user is signed in.
void showProtectionBookingSheet(
  BuildContext context, {
  required ProtectionPackage package,
  required MaintModel model,
  required String? groupId,
}) {
  final lang = sl<LocaleCubit>().state.languageCode;
  final brandKey = sl<ThemeCubit>().state.brandKey;
  showAppModalSheet<void>(
    context,
    backgroundColor: Theme.of(context).scaffoldBackgroundColor,
    builder: (_) => BlocProvider(
      create: (_) => ProtectionBookingCubit(
        repo: ProtectionRepository(sl<ApiClient>()),
        package: package,
        model: model,
        groupId: groupId,
        brandDbId: brandKey == 'lexus' ? '2' : '1',
        user: sl<AuthBloc>().state.user,
        lang: lang,
      ),
      child: const _BookingView(),
    ),
  );
}

final class _BookingView extends StatelessWidget {
  const _BookingView();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final cubit = context.watch<ProtectionBookingCubit>();
    final state = cubit.state;
    final lang = context.watch<LocaleCubit>().state.languageCode;
    final scheme = Theme.of(context).colorScheme;

    if (state.phase == ProtectionBookingPhase.done) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Booking received: check draws once (+ success haptic).
            const Center(child: CheckDraw(size: 52)),
            const SizedBox(height: 14),
            Text(t.protBooked,
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: context.rf(TypeScale.body), height: 1.5, fontWeight: FontWeight.w600)),
            const SizedBox(height: 18),
            FilledButton(
              style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(44),
                  shape: const StadiumBorder()),
              onPressed: () => Navigator.of(context).pop(),
              child: Text(t.commonDone),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding:
          EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Center(child: SheetHandle()),
            const SizedBox(height: 12),
            Text(t.protBookTitle,
                style: TextStyle(
                    fontSize: context.rf(TypeScale.title), fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${cubit.package.name(lang)} — ${cubit.model.name(lang)} ${cubit.model.year ?? ''}',
                    style: TextStyle(
                        fontSize: context.rf(TypeScale.small),
                        color: scheme.onSurfaceVariant),
                  ),
                ),
                PriceText(
                    price: cubit.package.price,
                    currency: '',
                    contactForPrice: '',
                    fontSize: context.rf(TypeScale.body)),
              ],
            ),
            const SizedBox(height: 16),

            // ── Branch ──
            AppDropdown<String>(
              label: t.protBranch,
              value: state.branchId,
              items: [
                for (final b in state.branches)
                  AppDropdownItem(value: b.id ?? '', label: b.name(lang)),
              ],
              onChanged: cubit.selectBranch,
            ),
            const SizedBox(height: 12),

            // ── Date ──
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(44),
                shape: RoundedRectangleBorder(
                    borderRadius: Corners.media),
                side:
                    BorderSide(color: scheme.outline.withValues(alpha: 0.8)),
                foregroundColor: scheme.onSurface,
              ),
              onPressed: () async {
                final now = DateTime.now();
                final picked = await showDatePicker(
                  context: context,
                  initialDate: state.date ?? now,
                  firstDate: now,
                  lastDate: now.add(const Duration(days: 60)),
                );
                if (picked != null) cubit.selectDate(picked);
              },
              icon: const Icon(Icons.calendar_month_outlined, size: IconSizes.m),
              label: Text(
                state.date == null
                    ? t.protPickDate
                    : '${state.date!.year}-${state.date!.month.toString().padLeft(2, '0')}-${state.date!.day.toString().padLeft(2, '0')}',
                style: TextStyle(
                    fontSize: context.rf(TypeScale.label), fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(height: 12),

            // ── Hours (live availability) ──
            if (state.hoursLoading)
              const Padding(
                padding: EdgeInsets.all(12),
                child: Center(
                    child: SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2.4))),
              )
            else if (state.date != null && state.hours.isEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(t.protNoHours,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: context.rf(TypeScale.small),
                        color: scheme.onSurfaceVariant)),
              )
            else if (state.hours.isNotEmpty)
              TimePills(
                hours: state.hours,
                selected: state.hour,
                onSelect: cubit.selectHour,
              ),
            const SizedBox(height: 12),

            Row(children: [
              Expanded(
                  child:
                      _Field(
 autofillHints: const [AutofillHints.givenName],controller: cubit.firstName, label: t.formFirstName)),
              const SizedBox(width: 10),
              Expanded(
                  child:
                      _Field(
 autofillHints: const [AutofillHints.familyName],controller: cubit.lastName, label: t.formLastName)),
            ]),
            const SizedBox(height: 12),
            _Field(
 autofillHints: const [AutofillHints.telephoneNumber],
                controller: cubit.phone,
                label: t.formPhone,
                keyboard: TextInputType.phone,
                ltr: true),
            const SizedBox(height: 12),
            _Field(
 autofillHints: const [AutofillHints.email],
                controller: cubit.email,
                label: t.formEmailOptional,
                keyboard: TextInputType.emailAddress,
                ltr: true),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                  child: _Field(
                      controller: cubit.meter,
                      label: t.offersMeter,
                      keyboard: TextInputType.number)),
              const SizedBox(width: 10),
              Expanded(
                  child: _Field(
                      controller: cubit.vin,
                      label: t.offersVinOptional,
                      ltr: true)),
            ]),
            const SizedBox(height: 12),
            _Field(controller: cubit.note, label: t.formNoteOptional, maxLines: 2),
            const SizedBox(height: 18),
            if (state.phase == ProtectionBookingPhase.failed || state.error)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(
                  state.error ? t.formCheckFields : t.offersSubmitFailed,
                  textAlign: TextAlign.center,
                  style:
                      TextStyle(color: scheme.error, fontSize: context.rf(TypeScale.small)),
                ),
              ),
            FilledButton(
              style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(44),
                  textStyle: TextStyle(fontFamily: kAppFontFamily, 
                      fontSize: context.rf(TypeScale.body), fontWeight: FontWeight.w700)),
              onPressed: state.phase == ProtectionBookingPhase.busy
                  ? null
                  : () => context.read<ProtectionBookingCubit>().submit(),
              child: state.phase == ProtectionBookingPhase.busy
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.4))
                  : Text(t.protConfirmBooking),
            ),
          ],
        ),
      ),
    );
  }
}

final class _Field extends StatelessWidget {
  const _Field({
    required this.controller,
    this.autofillHints,
    required this.label,
    this.keyboard,
    this.maxLines = 1,
    this.ltr = false,
  });

  final TextEditingController controller;
  final Iterable<String>? autofillHints;
  final String label;
  final TextInputType? keyboard;
  final int maxLines;
  final bool ltr;

  @override
  Widget build(BuildContext context) {
    return TextField(
      autofillHints: autofillHints,
      controller: controller,
      keyboardType: keyboard,
      maxLines: maxLines,
      textDirection: ltr ? TextDirection.ltr : null,
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(borderRadius: Corners.media),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
    );
  }
}
