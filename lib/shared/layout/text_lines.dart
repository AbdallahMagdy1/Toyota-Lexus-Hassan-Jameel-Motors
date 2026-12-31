import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Backlog r31 #40: line clamps that hold at normal text sizes and lift at
/// the accessibility sizes. At ≥ 1.3× system text a clamped name, title,
/// price or button label would hide its words behind «…», so the text
/// wraps instead and its box grows (swept at 1.5× and 2× on a 375 pt
/// phone in test/a11y/).
extension TextLines on BuildContext {
  /// [n] lines below 1.3× text; unlimited from 1.3× up.
  int? lines(int n) => largeText ? null : n;

  /// «…» below 1.3×; from 1.3× up the text wraps in full (an ellipsis
  /// with no line limit would still cut it to one line).
  TextOverflow get clip =>
      largeText ? TextOverflow.visible : TextOverflow.ellipsis;

  /// Whether the system text size is an accessibility size (≥ 1.3×).
  bool get largeText => MediaQuery.textScalerOf(this).scale(10) >= 13;
}

/// The smallest paint scale [WordSafeText] / [WordFit] apply.
const double kWordFitMinScale = 0.8;

/// The width of [text]'s widest word at the reader's text size: the room a
/// layout must give the text so [WordSafeText] never has to shrink it (a
/// row that cannot give it stacks or scrolls instead).
double widestWordWidth(BuildContext context, String text, TextStyle? style) {
  final base = DefaultTextStyle.of(context).style.merge(style);
  final scaler = MediaQuery.textScalerOf(context);
  final dir = Directionality.of(context);
  var w = 0.0;
  for (final word in text.split(RegExp('[ \t\n\u200B]+'))) {
    if (word.isEmpty) continue;
    final tp = TextPainter(
      text: TextSpan(text: word, style: base),
      textDirection: dir,
      textScaler: scaler,
      maxLines: 1,
    )..layout();
    if (tp.width > w) w = tp.width;
    tp.dispose();
  }
  return w;
}

/// [child] as an [Expanded] cell of a row, or as itself when the row is
/// [stacked] into a column (large text gives the text the full width).
Widget expandedUnless(bool stacked, Widget child) =>
    stacked ? child : Expanded(child: child);

/// Equal columns (stage labels under stage bars, segment labels) that
/// stack into one column when a [texts] word would not keep the reader's
/// size in its share of the width (2× text on a phone), instead of the
/// word shrinking or breaking.
final class EvenColumns extends StatelessWidget {
  const EvenColumns({
    super.key,
    required this.texts,
    required this.style,
    required this.children,
    this.chrome = 0,
    this.stackedGap = 4,
  });

  /// The text of each column (measured for its widest word).
  final List<String> texts;

  /// The style the columns draw [texts] in.
  final TextStyle style;

  /// One widget per column.
  final List<Widget> children;

  /// Width each column spends besides its text (padding, an icon).
  final double chrome;

  /// Gap between the stacked rows.
  final double stackedGap;

  @override
  Widget build(BuildContext context) {
    final need = texts.isEmpty
        ? 0.0
        : texts
              .map((t) => widestWordWidth(context, t, style))
              .reduce(math.max);
    return LayoutBuilder(
      builder: (context, box) {
        final share = box.maxWidth / math.max(1, children.length);
        // Below large text the columns hold (the stacked form is the
        // accessibility sizes' room).
        if (!context.largeText || need + chrome <= share) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [for (final c in children) Expanded(child: c)],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (i, c) in children.indexed) ...[
              if (i > 0) SizedBox(height: stackedGap),
              c,
            ],
          ],
        );
      },
    );
  }
}

/// [text] with its last space made unbreakable, so a headline never ends
/// on a one-word line (the last two words wrap together).
String noOrphan(String text) {
  final t = text.trimRight();
  final i = t.lastIndexOf(' ');
  return i <= 0 ? t : '${t.substring(0, i)}\u00A0${t.substring(i + 1)}';
}

/// [email] with break chances after «@» and «.» only (zero-width spaces),
/// so it never breaks inside a name part; [WordSafeText] measures each part
/// as a word.
String breakableEmail(String email) =>
    email.replaceAll('@', '@\u200B').replaceAll('.', '.\u200B');

/// Text that wraps only at spaces: when its longest word is wider than the
/// box (a long model name at 2× text, «LE Automatic» in a narrow column)
/// the text is drawn just small enough for that word to fit, instead of the
/// word breaking mid-way («لاندكروز/ر»). Works under IntrinsicHeight /
/// IntrinsicWidth (no LayoutBuilder): the paragraph is laid out wider and
/// painted scaled down by the same factor.
final class WordSafeText extends StatelessWidget {
  const WordSafeText(
    this.data, {
    super.key,
    this.style,
    this.maxLines,
    this.textAlign,
    this.textDirection,
  });

  final String data;
  final TextStyle? style;
  final int? maxLines;
  final TextAlign? textAlign;

  /// The text's own direction (an LTR e-mail in an Arabic page).
  final TextDirection? textDirection;

  @override
  Widget build(BuildContext context) => _WordFit(
    data: data,
    style: DefaultTextStyle.of(context).style.merge(style),
    scaler: MediaQuery.textScalerOf(context),
    textDirection: textDirection ?? Directionality.of(context),
    child: Text(
      data,
      style: style,
      maxLines: maxLines,
      textAlign: textAlign,
      textDirection: textDirection,
    ),
  );
}

/// A button or link label: one line when that needs no more than the
/// word-fit floor (scaled to fit), else it wraps at words — never inside a
/// word.
final class ButtonText extends StatelessWidget {
  const ButtonText(this.data, {super.key, this.style, this.textAlign});

  final String data;
  final TextStyle? style;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) => _WordFit(
    data: data,
    style: DefaultTextStyle.of(context).style.merge(style),
    scaler: MediaQuery.textScalerOf(context),
    textDirection: Directionality.of(context),
    oneLine: true,
    // Two lines (past the floor) are centred, like the one.
    child: Text(data, style: style, textAlign: textAlign ?? TextAlign.center),
  );
}

/// The one way an e-mail address is shown read-only: left to right, and
/// breaking only after «@» or «.» (each part a word; a part wider than the
/// box scales within the word-fit floor, never splits).
final class EmailText extends StatelessWidget {
  const EmailText(this.email, {super.key, this.style, this.textAlign});

  final String email;
  final TextStyle? style;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) => WordSafeText(
    breakableEmail(email.trim()),
    style: style,
    textAlign: textAlign,
    textDirection: TextDirection.ltr,
  );
}

/// Wraps an existing [child] Text so a word wider than the box never breaks
/// inside itself (the [WordSafeText] behaviour for widgets that build their
/// own Text, e.g. WsText). [data] / [style] must match the child's.
final class WordFit extends StatelessWidget {
  const WordFit({
    super.key,
    required this.data,
    required this.child,
    this.style,
  });

  final String data;
  final TextStyle? style;
  final Widget child;

  /// Smallest paint scale applied since the last reset, with its text
  /// (audit: how far the last-resort shrink went on a screen).
  static double debugMinScale = 1;
  static String debugMinText = '';

  @override
  Widget build(BuildContext context) => _WordFit(
    data: data,
    style: DefaultTextStyle.of(context).style.merge(style),
    scaler: MediaQuery.textScalerOf(context),
    textDirection: Directionality.of(context),
    child: child,
  );
}

final class _WordFit extends SingleChildRenderObjectWidget {
  const _WordFit({
    required this.data,
    required this.style,
    required this.scaler,
    required this.textDirection,
    required super.child,
    this.oneLine = false,
  });

  final String data;
  final TextStyle style;
  final TextScaler scaler;
  final TextDirection textDirection;
  final bool oneLine;

  @override
  _RenderWordFit createRenderObject(BuildContext context) =>
      _RenderWordFit(data, style, scaler, textDirection)..oneLine = oneLine;

  @override
  void updateRenderObject(BuildContext context, _RenderWordFit ro) => ro
    ..data = data
    ..style = style
    ..scaler = scaler
    ..textDirection = textDirection
    ..oneLine = oneLine;
}

final class _RenderWordFit extends RenderProxyBox {
  _RenderWordFit(this._data, this._style, this._scaler, this._dir);

  String _data;
  set data(String v) {
    if (v == _data) return;
    _data = v;
    _widest = null;
    _line = null;
    markNeedsLayout();
  }

  TextStyle _style;
  set style(TextStyle v) {
    if (v == _style) return;
    _style = v;
    _widest = null;
    _line = null;
    markNeedsLayout();
  }

  TextScaler _scaler;
  set scaler(TextScaler v) {
    if (v == _scaler) return;
    _scaler = v;
    _widest = null;
    _line = null;
    markNeedsLayout();
  }

  TextDirection _dir;
  set textDirection(TextDirection v) {
    if (v == _dir) return;
    _dir = v;
    _widest = null;
    _line = null;
    markNeedsLayout();
  }

  double? _widest;
  double _s = 1;

  /// The widest unbreakable run (a no-break space keeps «4\u00A0أسطوانات»
  /// together, so it is measured as one).
  double get widest => _widest ??= () {
    var w = 0.0;
    for (final word in _data.split(RegExp('[ \t\n\u200B]+'))) {
      if (word.isEmpty) continue;
      final tp = TextPainter(
        text: TextSpan(text: word, style: _style),
        textDirection: _dir,
        textScaler: _scaler,
        maxLines: 1,
      )..layout();
      if (tp.width > w) w = tp.width;
      tp.dispose();
    }
    return w;
  }();

  bool _oneLine = false;
  set oneLine(bool v) {
    if (v == _oneLine) return;
    _oneLine = v;
    markNeedsLayout();
  }

  double? _line;

  /// The whole text on one line ([oneLine] labels).
  double get line => _line ??= () {
    final tp = TextPainter(
      text: TextSpan(text: _data, style: _style),
      textDirection: _dir,
      textScaler: _scaler,
      maxLines: 1,
    )..layout();
    final w = tp.width;
    tp.dispose();
    return w;
  }();

  double _scaleFor(double maxWidth) {
    // A one-line label (a button) keeps one line while that needs no more
    // than the floor; past it, it wraps at words like any word-safe text.
    if (_oneLine && maxWidth.isFinite && line > 0) {
      if (line <= maxWidth) return 1;
      final s = maxWidth / line * 0.98;
      if (s >= kWordFitMinScale) return s;
    }
    if (!maxWidth.isFinite || widest <= maxWidth || widest <= 0) return 1;
    // Last resort only, and never below 80% of the reader's size: a box
    // too narrow for that must give the text room instead (the layout's
    // job), so the scale is floored rather than shrinking text unreadably.
    return math.max(kWordFitMinScale, (maxWidth / widest) * 0.98);
  }

  BoxConstraints _inner(BoxConstraints c, double s) => s == 1
      ? c
      : BoxConstraints(
          minWidth: c.minWidth / s,
          maxWidth: c.maxWidth / s,
          minHeight: c.minHeight / s,
          maxHeight: c.maxHeight.isFinite ? c.maxHeight / s : double.infinity,
        );

  @override
  double computeMinIntrinsicHeight(double width) {
    final s = _scaleFor(width);
    return (child?.getMinIntrinsicHeight(width / s) ?? 0) * s;
  }

  @override
  double computeMaxIntrinsicHeight(double width) {
    final s = _scaleFor(width);
    return (child?.getMaxIntrinsicHeight(width / s) ?? 0) * s;
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final c = child;
    if (c == null) return constraints.smallest;
    final s = _scaleFor(constraints.maxWidth);
    final inner = c.getDryLayout(_inner(constraints, s));
    return constraints.constrain(inner * s);
  }

  @override
  void performLayout() {
    final c = child;
    if (c == null) {
      size = constraints.smallest;
      return;
    }
    _s = _scaleFor(constraints.maxWidth);
    c.layout(_inner(constraints, _s), parentUsesSize: true);
    size = constraints.constrain(c.size * _s);
  }

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) {
    final d = child?.getDistanceToActualBaseline(baseline);
    return d == null ? null : d * _s;
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final c = child;
    if (c == null) return;
    // Audited at paint: only text on screen (a route under an opaque page
    // lays out but never paints).
    if (_s < WordFit.debugMinScale) {
      WordFit.debugMinScale = _s;
      WordFit.debugMinText = _data;
    }
    if (_s == 1) {
      context.paintChild(c, offset);
      return;
    }
    context.pushTransform(
      needsCompositing,
      offset,
      Matrix4.diagonal3Values(_s, _s, 1),
      (ctx, o) => ctx.paintChild(c, o),
    );
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    if (_s != 1) transform.scaleByDouble(_s, _s, 1, 1);
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    final c = child;
    if (c == null) return false;
    return result.addWithPaintTransform(
      transform: _s == 1 ? null : Matrix4.diagonal3Values(_s, _s, 1),
      position: position,
      hitTest: (r, p) => c.hitTest(r, position: p),
    );
  }
}

/// The one-line width of [text] at the reader's text size.
double lineTextWidth(BuildContext context, String text, TextStyle? style) {
  final tp = TextPainter(
    text: TextSpan(
      text: text,
      style: DefaultTextStyle.of(context).style.merge(style),
    ),
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
    maxLines: 1,
  )..layout();
  final w = tp.width;
  tp.dispose();
  return w;
}

/// A text block with a button beside it (board BookingCar «لديك حساب؟ ·
/// تسجيل الدخول»): side by side while the text keeps at least its widest
/// word and a readable share of the row, else the button drops under the
/// text — the text never breaks inside a word («المحفو/ظة» at 2× on 320).
final class TextBesideAction extends StatelessWidget {
  const TextBesideAction({
    super.key,
    required this.text,
    required this.action,
    required this.texts,
    required this.actionLabel,
    this.actionStyle,
    this.actionPadding = 32,
    this.gap = 12,
  });

  final Widget text;
  final Widget action;

  /// The strings (with their styles) [text] shows, for their widest word.
  final List<(String, TextStyle?)> texts;

  /// The button's label and style, for its width (+ [actionPadding]).
  final String actionLabel;
  final TextStyle? actionStyle;
  final double actionPadding;
  final double gap;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final actionW =
          lineTextWidth(context, actionLabel, actionStyle) + actionPadding;
      final word = texts.fold<double>(
        0,
        (m, e) => math.max(m, widestWordWidth(context, e.$1, e.$2)),
      );
      final room = c.maxWidth - gap - actionW;
      final beside = room >= math.max(word, c.maxWidth * 0.4);
      if (beside) {
        return Row(
          children: [
            Expanded(child: text),
            SizedBox(width: gap),
            action,
          ],
        );
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          text,
          SizedBox(height: gap - 2),
          Align(alignment: AlignmentDirectional.centerStart, child: action),
        ],
      );
    },
  );
}
