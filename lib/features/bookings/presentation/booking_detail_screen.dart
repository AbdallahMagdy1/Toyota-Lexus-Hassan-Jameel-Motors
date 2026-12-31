import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/routes.dart';
import '../../../core/design/tokens.dart';
import '../../../core/di/injector.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/load_failure.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/theme_factory.dart' show kAppFontFamily;
import '../../../core/utils/responsive.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/contact/need_help_link.dart';
import '../../../shared/widgets/action_pair.dart';
import '../../../shared/widgets/app_states.dart';
import '../../../shared/widgets/back_header.dart';
import '../../../shared/widgets/copyable_value.dart';
import '../../home/presentation/widgets/home_bits.dart'
    show softCardDecoration;
import '../../settings/bloc/locale_cubit.dart';
import '../bloc/bookings_cubit.dart';
import '../data/bookings_repository.dart';
import '../domain/booking.dart';
import 'booking_bits.dart';

/// One booking's tracking (the app's twin of the website's /booking/{guid}
/// page): what and when, the stage rail (received, contacted, confirmed,
/// visit done; missed / cancelled end it), the history, and cancel /
/// «احجز من جديد».
final class BookingDetailScreen extends StatelessWidget {
  const BookingDetailScreen({super.key, required this.guid, this.repository});

  final String guid;

  /// Tests inject a fake; the app builds the real one.
  final BookingsRepository? repository;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => BookingDetailCubit(
        repository ?? BookingsRepository(sl<ApiClient>()),
        guid: guid,
      ),
      child: const _DetailView(),
    );
  }
}

final class _DetailView extends StatelessWidget {
  const _DetailView();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final state = context.watch<BookingDetailCubit>().state;
    final cubit = context.read<BookingDetailCubit>();
    final lang = context.watch<LocaleCubit>().state.languageCode;
    final detail = state.detail;

    final Widget body;
    if (detail == null && state.loading) {
      body = SkeletonList(itemCount: 3, itemHeight: context.rs(140));
    } else if (detail == null) {
      final notFound = state.failure == LoadFailureKind.notFound;
      body = ListView(
        padding: EdgeInsets.fromLTRB(
          context.rs(16),
          context.rs(48),
          context.rs(16),
          context.rs(110),
        ),
        children: [
          if (notFound)
            AppEmptyState(
              key: const ValueKey('booking-not-found'),
              icon: Icons.event_busy_outlined,
              title: t.bkNotFoundTitle,
              message: t.bkNotFoundBody,
              actionLabel: t.bkOpenList,
              onAction: () => context.go(Routes.bookings),
              compact: true,
            )
          else
            AppErrorState(
              key: const ValueKey('booking-error'),
              title: t.stateErrorTitle,
              message: t.stateErrorBody,
              retryLabel: t.stateRetry,
              onRetry: cubit.load,
              compact: true,
            ),
        ],
      );
    } else {
      final b = detail.booking;
      body = RefreshIndicator(
        onRefresh: cubit.refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
            context.rs(16),
            context.rs(6),
            context.rs(16),
            context.rs(110),
          ),
          children: [
            _HeaderCard(booking: b, lang: lang),
            SizedBox(height: context.rs(Space.m)),
            _StageRail(detail: detail),
            if (detail.events.isNotEmpty) ...[
              SizedBox(height: context.rs(Space.m)),
              _Timeline(events: detail.events, lang: lang),
            ],
            if (b.canCancel || b.status.isEndState) ...[
              SizedBox(height: context.rs(Space.l)),
              _Actions(booking: b, cancelling: state.cancelling),
            ],
            if ((b.refNo ?? '').isNotEmpty) ...[
              SizedBox(height: context.rs(Space.s)),
              NeedHelpLink(topic: t.bkRef(b.refNo!)),
            ],
          ],
        ),
      );
    }

    return Column(
      children: [
        SafeArea(bottom: false, child: BackHeader(title: t.bkDetailTitle)),
        Expanded(child: body),
      ],
    );
  }
}

/// What, its number and status, then when / where / which car.
final class _HeaderCard extends StatelessWidget {
  const _HeaderCard({required this.booking, required this.lang});

  final Booking booking;
  final String lang;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final b = booking;
    final muted = TextStyle(
      fontSize: context.rf(TypeScale.small),
      color: scheme.onSurfaceVariant,
    );
    final rows = <(String, String)>[
      if (bookingSlotText(b, lang) case final slot?) (t.bkSlot, slot),
      if (b.branch(lang) case final branch?) (t.bkBranch, branch),
      if (b.model case final model?) (t.bkCar, model),
      if (b.createdAt case final at?)
        (t.bkRequestedOn, bookingStampText(at, lang)),
    ];
    return Container(
      padding: EdgeInsets.all(context.rs(Space.l)),
      decoration: softCardDecoration(context, radius: Radii.card),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  b.isOffer ? t.bkKindOffer : t.bkKindMaint,
                  style: muted,
                ),
              ),
              BookingStatusBadge(booking: b, lang: lang),
            ],
          ),
          SizedBox(height: context.rs(6)),
          Semantics(
            header: true,
            child: Text(
              b.title(lang) ?? (b.isOffer ? t.bkKindOffer : t.bkKindMaint),
              style: TextStyle(
                fontSize: context.rf(TypeScale.title),
                fontWeight: FontWeight.w800,
                height: 1.35,
              ),
            ),
          ),
          if ((b.refNo ?? '').isNotEmpty) ...[
            SizedBox(height: context.rs(4)),
            // Long-press copies the booking number.
            LongPressCopy(
              label: t.bkRefLabel,
              value: b.refNo!,
              child: Text(t.bkRef(b.refNo!), style: muted),
            ),
          ],
          if (rows.isNotEmpty) ...[
            SizedBox(height: context.rs(Space.m)),
            Divider(height: 1, color: scheme.outlineVariant),
            for (final (label, value) in rows)
              Padding(
                padding: EdgeInsets.only(top: context.rs(Space.m)),
                child: MergeSemantics(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: context.rs(96),
                        child: Text(label, style: muted),
                      ),
                      Expanded(
                        child: Text(
                          value,
                          style: TextStyle(
                            fontSize: context.rf(TypeScale.body),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

enum _Step { done, current, todo, end }

/// The stage rail: received, contacted, confirmed, visit done. A missed or
/// cancelled booking shows that end state in place of the next step.
final class _StageRail extends StatelessWidget {
  const _StageRail({required this.detail});

  final BookingDetail detail;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final status = detail.booking.status;
    final steps = <(String, _Step)>[];
    if (status.isEndState) {
      final reached = detail.reachedStep;
      for (var i = 0; i <= reached; i++) {
        steps.add((bookingStageLabel(t, BookingStatus.rail[i]), _Step.done));
      }
      steps.add((bookingStageLabel(t, status), _Step.end));
    } else {
      final at = status.railIndex < 0 ? 0 : status.railIndex;
      for (var i = 0; i < BookingStatus.rail.length; i++) {
        steps.add((
          bookingStageLabel(t, BookingStatus.rail[i]),
          i < at || (i == at && status == BookingStatus.attended)
              ? _Step.done
              : i == at
              ? _Step.current
              : _Step.todo,
        ));
      }
    }
    final endColor = bookingStatusColor(context, status);

    Widget node(_Step s) {
      final size = context.rs(22);
      return switch (s) {
        _Step.done => Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: scheme.onSurface,
          ),
          child: Icon(Icons.check_rounded, size: IconSizes.s, color: scheme.surface),
        ),
        _Step.current => Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: scheme.primary, width: 2),
          ),
          child: Center(
            child: Container(
              width: size / 2.6,
              height: size / 2.6,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: scheme.primary,
              ),
            ),
          ),
        ),
        _Step.todo => Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: scheme.outlineVariant, width: 2),
          ),
        ),
        _Step.end => Container(
          width: size,
          height: size,
          decoration: BoxDecoration(shape: BoxShape.circle, color: endColor),
          child: Icon(
            status == BookingStatus.noShow
                ? Icons.priority_high_rounded
                : Icons.close_rounded,
            size: IconSizes.s,
            color: AppPalette.of(context).onStatus,
          ),
        ),
      };
    }

    return Container(
      padding: EdgeInsets.all(context.rs(Space.l)),
      decoration: softCardDecoration(context, radius: Radii.card),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            t.bkProgress,
            style: TextStyle(
              fontSize: context.rf(TypeScale.body),
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: context.rs(Space.m)),
          for (final (i, (label, s)) in steps.indexed)
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Column(
                    children: [
                      node(s),
                      if (i < steps.length - 1)
                        Expanded(
                          child: Container(
                            width: 2,
                            margin: EdgeInsets.symmetric(
                              vertical: context.rs(2),
                            ),
                            color: s == _Step.done
                                ? scheme.onSurface
                                : scheme.outlineVariant,
                          ),
                        ),
                    ],
                  ),
                  SizedBox(width: context.rs(Space.m)),
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(
                        top: context.rs(1),
                        bottom: i < steps.length - 1 ? context.rs(18) : 0,
                      ),
                      child: Text(
                        label,
                        style: TextStyle(
                          fontSize: context.rf(TypeScale.body),
                          fontWeight: s == _Step.todo
                              ? FontWeight.w500
                              : FontWeight.w700,
                          color: switch (s) {
                            _Step.todo => scheme.onSurfaceVariant,
                            _Step.end => endColor,
                            _ => scheme.onSurface,
                          },
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// «سجل الحجز»: the public history, oldest first (status changes, the
/// messages we sent, notes from the team).
final class _Timeline extends StatelessWidget {
  const _Timeline({required this.events, required this.lang});

  final List<BookingEvent> events;
  final String lang;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: EdgeInsets.all(context.rs(Space.l)),
      decoration: softCardDecoration(context, radius: Radii.card),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            t.bkTimeline,
            style: TextStyle(
              fontSize: context.rf(TypeScale.body),
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: context.rs(Space.s)),
          for (final e in events)
            Padding(
              padding: EdgeInsets.only(top: context.rs(Space.s)),
              child: MergeSemantics(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: EdgeInsets.only(top: context.rs(2)),
                      child: Icon(
                        e.isSms ? Icons.sms_outlined : Icons.circle,
                        size: e.isSms ? IconSizes.s : 8,
                        color: e.isSms
                            ? AppPalette.of(context).info
                            : bookingStatusColor(context, e.status),
                      ),
                    ),
                    SizedBox(width: context.rs(Space.s)),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            e.label(lang) ??
                                (e.isSms
                                    ? t.bkSmsSent
                                    : bookingStageLabel(t, e.status)),
                            style: TextStyle(
                              fontSize: context.rf(TypeScale.label),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (e.note case final note?)
                            Text(
                              note,
                              style: TextStyle(
                                fontSize: context.rf(TypeScale.small),
                                height: 1.5,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          if (e.createdAt case final at?)
                            Text(
                              bookingStampText(at, lang),
                              style: TextStyle(
                                fontSize: context.rf(TypeScale.caption),
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Cancel (while the booking can still be cancelled) and «احجز من جديد»
/// (missed or cancelled).
final class _Actions extends StatelessWidget {
  const _Actions({required this.booking, required this.cancelling});

  final Booking booking;
  final bool cancelling;

  Future<void> _cancel(BuildContext context) async {
    final t = AppLocalizations.of(context);
    final cubit = context.read<BookingDetailCubit>();
    final messenger = ScaffoldMessenger.of(context);
    final lang = context.read<LocaleCubit>().state.languageCode;
    final reason = await showDialog<String>(
      context: context,
      builder: (_) => const _CancelDialog(),
    );
    if (reason == null) return;
    final r = await cubit.cancel(reason: reason);
    // The server's reason is Arabic only.
    final err = r.error;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            r.ok
                ? t.bkCancelDone
                : (lang == 'ar' && err != null ? err : t.bkCancelFailed),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final danger = AppPalette.of(context).danger;
    final buttonText = TextStyle(
      fontFamily: kAppFontFamily,
      fontSize: context.rf(TypeScale.title),
      fontWeight: FontWeight.w700,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (booking.status.isEndState)
          FilledButton(
            key: const ValueKey('booking-rebook'),
            style: FilledButton.styleFrom(
              minimumSize: Size.fromHeight(context.rs(52)),
              shape: RoundedRectangleBorder(borderRadius: Corners.control),
              textStyle: buttonText,
            ),
            onPressed: () => rebookBooking(context, booking),
            child: Text(t.bkRebook),
          ),
        if (booking.canCancel)
          OutlinedButton(
            key: const ValueKey('booking-cancel'),
            style: OutlinedButton.styleFrom(
              minimumSize: Size.fromHeight(context.rs(52)),
              foregroundColor: danger,
              side: BorderSide(color: danger.withValues(alpha: 0.5)),
              shape: RoundedRectangleBorder(borderRadius: Corners.control),
              textStyle: buttonText,
            ),
            onPressed: cancelling ? null : () => _cancel(context),
            child: cancelling
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(t.bkCancel),
          ),
      ],
    );
  }
}

/// Confirm step with an optional reason. Pops the reason (maybe empty) on
/// confirm, null when the customer keeps the booking.
final class _CancelDialog extends StatefulWidget {
  const _CancelDialog();

  @override
  State<_CancelDialog> createState() => _CancelDialogState();
}

final class _CancelDialogState extends State<_CancelDialog> {
  final _reason = TextEditingController();

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(
        t.bkCancelTitle,
        style: const TextStyle(
          fontSize: TypeScale.bodyLarge,
          fontWeight: FontWeight.w700,
        ),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(t.bkCancelBody),
          const SizedBox(height: 12),
          TextField(
            key: const ValueKey('booking-cancel-reason'),
            controller: _reason,
            maxLength: 300,
            minLines: 1,
            maxLines: 3,
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(hintText: t.bkCancelReasonHint),
          ),
        ],
      ),
      actions: [
        ActionPair(
          secondaryLabel: t.bkCancelKeep,
          primaryLabel: t.bkCancelConfirm,
          labelStyle: Theme.of(context).textTheme.labelLarge ?? const TextStyle(),
          hPadding: 24,
          secondary: TextButton(
            style: TextButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            onPressed: () => Navigator.of(context).pop(),
            child: Text(t.bkCancelKeep, textAlign: TextAlign.center),
          ),
          primary: FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            onPressed: () => Navigator.of(context).pop(_reason.text.trim()),
            child: Text(t.bkCancelConfirm, textAlign: TextAlign.center),
          ),
        ),
      ],
    );
  }
}
