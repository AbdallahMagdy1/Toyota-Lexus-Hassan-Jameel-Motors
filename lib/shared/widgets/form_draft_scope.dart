import 'dart:async';

import 'package:flutter/foundation.dart' show mapEquals;
import 'package:flutter/material.dart';

import '../../core/design/tokens.dart';
import '../../core/di/injector.dart';
import '../../core/storage/form_drafts.dart';
import '../../core/utils/responsive.dart';
import '../../features/auth/bloc/auth_bloc.dart';
import '../../l10n/app_localizations.dart';

/// Keeps a long form's local draft (backlog r31 #34): the text fields
/// [fields] returns are saved every few seconds while they change, when
/// the app goes to the background and when the form closes; reopening the
/// form offers «تابع من حيث توقفت» in the [DraftResumeSlot] the form
/// places at the top of its fields. [FormDraftScope.sent] after a
/// successful submit drops the draft.
final class FormDraftScope extends StatefulWidget {
  const FormDraftScope({
    super.key,
    required this.form,
    required this.fields,
    required this.child,
    this.onRestore,
    this.user,
    this.saveEvery = const Duration(seconds: 3),
  });

  /// The form and its subject («finance:camry-2026», «complaint»).
  final String form;

  /// The current text fields by name (read on every save).
  final Map<String, TextEditingController> Function() fields;

  /// Applies a restored draft when the form creates fields lazily (the
  /// sell-car wizard); default: sets each named field's text.
  final void Function(Map<String, String> values)? onRestore;

  /// The signed-in user id; null → the app's session (guest → «guest»).
  final String? user;
  final Duration saveEvery;
  final Widget child;

  /// The form was sent: forget its draft (call before closing it) — from
  /// a context under the scope; a form whose state sits above it keeps a
  /// `GlobalKey<FormDraftScopeState>` and calls [FormDraftScopeState.sent].
  static Future<void> sent(BuildContext context) async {
    final s = context.findAncestorStateOfType<FormDraftScopeState>();
    if (s != null) await s.sent();
  }

  @override
  State<FormDraftScope> createState() => FormDraftScopeState();
}

final class FormDraftScopeState extends State<FormDraftScope>
    with WidgetsBindingObserver {
  FormDraft? _offer;
  Timer? _timer;
  Map<String, String> _last = const {};
  bool _done = false;

  String get _user {
    if (widget.user != null) return widget.user!;
    try {
      final id = sl<AuthBloc>().state.user?.userId;
      return id == null ? 'guest' : '$id';
    } catch (_) {
      return 'guest';
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _last = _snapshot();
    unawaited(_load());
    _timer = Timer.periodic(widget.saveEvery, (_) => _saveIfChanged());
  }

  Future<void> _load() async {
    final d = await FormDrafts.instance.load(widget.form, user: _user);
    if (!mounted || d == null) return;
    // Nothing to offer when the form already shows exactly that.
    final now = _snapshot();
    final differs = d.fields.entries.any((e) => (now[e.key] ?? '') != e.value);
    if (differs) setState(() => _offer = d);
  }

  Map<String, String> _snapshot() {
    try {
      return {
        for (final e in widget.fields().entries) e.key: e.value.text,
      };
    } catch (_) {
      // A controller already disposed (the form is closing).
      return _last;
    }
  }

  void _saveIfChanged() {
    if (_done || _offer != null) return;
    final now = _snapshot();
    if (mapEquals(now, _last)) return;
    _last = now;
    unawaited(FormDrafts.instance.save(widget.form, now, user: _user));
  }

  void _restore() {
    final d = _offer;
    if (d == null) return;
    final apply = widget.onRestore;
    if (apply != null) {
      apply(d.fields);
    } else {
      final f = widget.fields();
      d.fields.forEach((k, v) => f[k]?.text = v);
    }
    setState(() => _offer = null);
    _last = _snapshot();
  }

  void _discard() {
    setState(() => _offer = null);
    unawaited(FormDrafts.instance.clear(widget.form, user: _user));
    // A fresh start may be saved again.
    unawaited(FormDrafts.instance.load(widget.form, user: _user));
    _last = _snapshot();
  }

  /// The form was sent: its draft is dropped and no longer saved.
  Future<void> sent() async {
    _done = true;
    _timer?.cancel();
    await FormDrafts.instance.clear(widget.form, user: _user);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _saveIfChanged();
    }
  }

  @override
  void dispose() {
    _saveIfChanged();
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _DraftOffer(
    offer: _offer,
    onResume: _restore,
    onDiscard: _discard,
    child: widget.child,
  );
}

final class _DraftOffer extends InheritedWidget {
  const _DraftOffer({
    required this.offer,
    required this.onResume,
    required this.onDiscard,
    required super.child,
  });

  final FormDraft? offer;
  final VoidCallback onResume;
  final VoidCallback onDiscard;

  @override
  bool updateShouldNotify(_DraftOffer old) => old.offer != offer;
}

/// «تابع من حيث توقفت» — where the form wants it (above its first field);
/// nothing when there is no saved draft.
final class DraftResumeSlot extends StatelessWidget {
  const DraftResumeSlot({super.key, this.padding = EdgeInsets.zero});

  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final o = context.dependOnInheritedWidgetOfExactType<_DraftOffer>();
    if (o == null || o.offer == null) return const SizedBox.shrink();
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: padding,
      child: Semantics(
        container: true,
        liveRegion: true,
        child: Container(
          key: const ValueKey('draft-resume'),
          padding: EdgeInsets.all(context.rs(Space.m)),
          decoration: BoxDecoration(
            color: scheme.primaryContainer,
            borderRadius: Corners.card,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.history_rounded,
                    size: IconSizes.m,
                    color: scheme.onPrimaryContainer,
                  ),
                  SizedBox(width: context.rs(Space.s)),
                  Expanded(
                    child: Text(
                      t.draftResumeTitle,
                      style: TextStyle(
                        fontSize: context.rf(TypeScale.body),
                        fontWeight: FontWeight.w700,
                        color: scheme.onPrimaryContainer,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: context.rs(Space.xs)),
              Text(
                t.draftResumeBody,
                style: TextStyle(
                  fontSize: context.rf(TypeScale.small),
                  height: 1.5,
                  color: scheme.onPrimaryContainer,
                ),
              ),
              SizedBox(height: context.rs(Space.s)),
              Wrap(
                spacing: context.rs(Space.s),
                runSpacing: context.rs(Space.xs),
                children: [
                  FilledButton(
                    key: const ValueKey('draft-resume-go'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(TapTarget.min, TapTarget.min),
                    ),
                    onPressed: o.onResume,
                    child: Text(t.draftResume),
                  ),
                  TextButton(
                    key: const ValueKey('draft-resume-discard'),
                    style: TextButton.styleFrom(
                      minimumSize: const Size(TapTarget.min, TapTarget.min),
                      foregroundColor: scheme.onPrimaryContainer,
                    ),
                    onPressed: o.onDiscard,
                    child: Text(t.draftDiscard),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
