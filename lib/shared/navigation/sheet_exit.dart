import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../core/di/injector.dart';

/// Leaves every sheet / dialog / pushed page (the pageless routes) over the
/// router's pages, then goes to [location] (or pushes it with [push]).
///
/// The app's sheets live on the ROOT navigator; a `context.go` / `push`
/// from one changes the pages UNDER it, so the destination opened behind
/// the sheet and only showed once the sheet was closed — worse with a
/// sheet over a sheet (the finance lead sheet over the offer sheet: its
/// «Track» popped itself, the offer sheet stayed on top). Every CTA that
/// navigates out of a sheet goes through here.
void goFromSheet(BuildContext context, String location, {bool push = false}) {
  final router = GoRouter.maybeOf(context) ?? sl<GoRouter>();
  final local = Navigator.maybeOf(context);
  final root = Navigator.maybeOf(context, rootNavigator: true);
  bool page(Route<dynamic> r) => r.settings is Page || r.isFirst;
  // The nearest navigator first (a sheet on a nested navigator), then the
  // root one, where the app's sheets sit.
  if (local != null && local != root) local.popUntil(page);
  root?.popUntil(page);
  if (push) {
    router.push(location);
  } else {
    router.go(location);
  }
}
