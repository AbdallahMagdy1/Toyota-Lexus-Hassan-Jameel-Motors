import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/routes.dart';
import '../../../core/network/connectivity_status.dart';
import '../../../core/network/data_freshness.dart';
import '../../../core/utils/responsive.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/offline_state.dart';
import '../../offers/bloc/offers_cubit.dart';
import '../../../core/design/tokens.dart';

/// Phone store under the State_Error board's rules:
/// - API unreachable and the catalog never loaded → the board's full
///   offline page (banner, «المتجر», «تعذّر تحميل المتجر» + retry).
/// - API unreachable but content is on screen (disk cache) → the banner
///   above the content.
/// - Otherwise the store as is. Every retry rebuilds [child] so its
///   sections load again.
final class StoreOfflineGate extends StatelessWidget {
  const StoreOfflineGate({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final status = ConnectivityStatus.instance;
    return ValueListenableBuilder<int>(
      valueListenable: status.attempt,
      builder: (context, attempt, _) => ValueListenableBuilder<bool>(
        valueListenable: status.offline,
        builder: (context, offline, _) {
          final content = KeyedSubtree(key: ValueKey(attempt), child: child);
          if (!offline) return content;
          void retry() {
            status.retry();
            context.read<OffersCubit>().load();
          }

          final failed = context.select(
            (OffersCubit c) => c.state.status == OffersStatus.error,
          );
          if (!failed) {
            // r31 #29: the content under it is the SWR disk copy — say
            // how old it is.
            final banner = ValueListenableBuilder<DateTime?>(
              valueListenable: DataFreshness.instance.of(
                DataFreshness.catalog,
              ),
              builder: (context, at, _) =>
                  OfflineBanner(onRetry: retry, updatedAt: at),
            );
            return Column(
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    context.rs(16),
                    0,
                    context.rs(16),
                    context.rs(12),
                  ),
                  child: banner,
                ),
                Expanded(child: content),
              ],
            );
          }
          return OfflineStorePage(
            banner: OfflineBanner(onRetry: retry),
            onRetry: retry,
          );
        },
      ),
    );
  }
}

/// The State_Error board's page body (below the app header).
final class OfflineStorePage extends StatelessWidget {
  const OfflineStorePage({super.key, required this.banner, this.onRetry});

  final Widget banner;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return ListView(
      padding: EdgeInsets.fromLTRB(
        context.rs(16),
        // State_Error: the banner sits ~20 pt under the header.
        context.rs(20),
        context.rs(16),
        MediaQuery.paddingOf(context).bottom + context.rs(24),
      ),
      children: [
        banner,
        SizedBox(height: context.rs(18)),
        Semantics(
          header: true,
          container: true,
          child: Text(
            t.storeTitle,
            style: TextStyle(
              fontSize: context.rf(TypeScale.display),
              height: 1.35,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        // Board: the column's 18 px gap plus a 60 px margin.
        SizedBox(height: context.rs(78)),
        OfflineErrorState(
          title: t.offlineStoreTitle,
          onRetry: onRetry,
          onContact: () => context.push(Routes.contact),
        ),
      ],
    );
  }
}
