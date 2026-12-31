import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';

/// Opens a shared link's detail (a car, a part …) once, when its screen
/// is [ready] (backlog r31 #32). [open] returns false when the item no
/// longer exists: the screen stays and a snackbar says «لم يعد هذا متاحًا»
/// instead of a silent nothing.
final class DeepLinkOnce extends StatefulWidget {
  const DeepLinkOnce({
    super.key,
    required this.active,
    required this.ready,
    required this.open,
    required this.child,
  });

  /// False → no link to open (the screen opened normally).
  final bool active;

  /// The data [open] needs is loaded (or it fetches on its own: true).
  final bool ready;
  final Future<bool> Function(BuildContext context) open;
  final Widget child;

  @override
  State<DeepLinkOnce> createState() => _DeepLinkOnceState();
}

final class _DeepLinkOnceState extends State<DeepLinkOnce> {
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _maybeOpen();
  }

  @override
  void didUpdateWidget(DeepLinkOnce oldWidget) {
    super.didUpdateWidget(oldWidget);
    _maybeOpen();
  }

  void _maybeOpen() {
    if (_done || !widget.active || !widget.ready) return;
    _done = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final messenger = ScaffoldMessenger.maybeOf(context);
      final gone = AppLocalizations.of(context).linkItemGone;
      var ok = false;
      try {
        ok = await widget.open(context);
      } catch (_) {
        ok = false;
      }
      if (!ok) messenger?.showSnackBar(SnackBar(content: Text(gone)));
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Shows «لم يعد هذا متاحًا» (a link whose item is gone).
void showLinkItemGone(BuildContext context) {
  ScaffoldMessenger.maybeOf(context)?.showSnackBar(
    SnackBar(content: Text(AppLocalizations.of(context).linkItemGone)),
  );
}
