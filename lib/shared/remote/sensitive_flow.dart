import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Screens no remote popup may cover (docs/REMOTE_CONFIG_SPEC.md §3.4 rule
/// 4): payment / checkout pages, the OTP code, the purchase wizard. Each one
/// wraps its content in [SensitiveFlowScope]; while any is mounted,
/// [SensitiveFlow.active] is true and the popup presenter waits.
abstract final class SensitiveFlow {
  static final ValueNotifier<int> _count = ValueNotifier(0);

  static ValueListenable<int> get count => _count;

  static bool get active => _count.value > 0;

  @visibleForTesting
  static void debugReset() => _count.value = 0;
}

/// Marks its subtree as a payment / checkout / OTP / purchase step. Draws
/// nothing of its own (the child is returned as is).
final class SensitiveFlowScope extends StatefulWidget {
  const SensitiveFlowScope({super.key, required this.child});

  final Widget child;

  @override
  State<SensitiveFlowScope> createState() => _SensitiveFlowScopeState();
}

final class _SensitiveFlowScopeState extends State<SensitiveFlowScope> {
  @override
  void initState() {
    super.initState();
    SensitiveFlow._count.value++;
  }

  @override
  void dispose() {
    SensitiveFlow._count.value--;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
