import '../../shared/layout/text_lines.dart';
import '../../core/theme/app_palette.dart' show MediaInk;
import 'dart:math' as math;

import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/config/feature_flags.dart';
import '../../core/di/injector.dart';
import '../../core/network/api_client.dart';
import '../../core/utils/responsive.dart';
import '../../l10n/app_localizations.dart';
import '../../core/network/load_failure.dart';
import '../../shared/widgets/offline_state.dart' show OfflineAwareError;
import '../../shared/navigation/sheet_routes.dart';
import '../../shared/share/platform_share.dart';
import '../../shared/share/site_links.dart';
import '../../shared/widgets/back_header.dart';
import '../../shared/widgets/app_states.dart';
import '../../shared/widgets/pressable.dart';
import '../home/presentation/widgets/home_bits.dart';
import '../settings/bloc/locale_cubit.dart';
import '../settings/bloc/theme_cubit.dart';
import 'content_models.dart';
import 'content_repository.dart';
import '../../shared/widgets/app_media.dart';
import '../../core/format/app_dates.dart';
import '../../core/design/tokens.dart';

/// News — the website's /news for mobile: one payload, brand-filtered
/// client-side, article opens as a sheet.
final class NewsScreen extends StatelessWidget {
  const NewsScreen({super.key, this.initialSlug});

  /// Deep-link to a SPECIFIC article (its slug) — opens that article's sheet.
  final String? initialSlug;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => _NewsCubit(ContentRepository(sl<ApiClient>())),
      child: _NewsView(initialSlug: initialSlug),
    );
  }
}

final class _NewsState extends Equatable {
  const _NewsState({
    this.loading = true,
    this.items = const [],
    this.failure,
  });

  final bool loading;
  final List<NewsItem> items;

  /// The list could not be loaded (r31 #28): error + retry, not «لا توجد
  /// أخبار».
  final LoadFailure? failure;

  @override
  List<Object?> get props => [loading, items, failure];
}

final class _NewsCubit extends Cubit<_NewsState> {
  _NewsCubit(this._repo) : super(const _NewsState()) {
    load();
  }

  final ContentRepository _repo;

  Future<void> load() async {
    // A refresh keeps what is on screen; the first load shows skeletons.
    if (state.items.isEmpty) emit(const _NewsState());
    try {
      final items = await _repo.newsOrThrow();
      if (!isClosed) emit(_NewsState(loading: false, items: items));
    } on LoadFailure catch (f) {
      if (isClosed) return;
      // Something already on screen stays; only an empty page errors.
      emit(_NewsState(
        loading: false,
        items: state.items,
        failure: state.items.isEmpty ? f : null,
      ));
    }
  }
}

final class _NewsView extends StatefulWidget {
  const _NewsView({this.initialSlug});

  final String? initialSlug;

  @override
  State<_NewsView> createState() => _NewsViewState();
}

final class _NewsViewState extends State<_NewsView> {
  /// Selected category chip (null = «لك», everything).
  String? _category;

  @override
  void initState() {
    super.initState();
    // Deep-link: open the specific article. The sheet re-fetches the body by
    // slug, so a slug-only NewsItem is enough.
    final slug = widget.initialSlug;
    if (slug != null && slug.isNotEmpty) {
      final lang = sl<LocaleCubit>().state.languageCode;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _openArticle(context, NewsItem(id: 0, slugEn: slug), lang);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final state = context.watch<_NewsCubit>().state;
    final cubit = context.read<_NewsCubit>();
    final lang = context.watch<LocaleCubit>().state.languageCode;
    final brandKey = context.select((ThemeCubit c) => c.state.brandKey);
    final wantedDbId = brandKey == 'lexus' ? '2' : '1';
    final scheme = Theme.of(context).colorScheme;
    final all = state.items
        .where((n) => n.visibleForBrand(wantedDbId))
        .toList();
    // Mockup News: category chips + «الأكثر قراءة», only when the API
    // carries categories / read counts (FeatureFlags.newsCategories).
    final categories = FeatureFlags.newsCategories
        ? <String>{
            for (final n in all)
              if (n.category(lang) != null) n.category(lang)!,
          }.toList()
        : const <String>[];
    final selected = categories.contains(_category) ? _category : null;
    final items = selected == null
        ? all
        : all.where((n) => n.category(lang) == selected).toList();
    final mostRead = FeatureFlags.newsCategories
        ? ([
                for (final n in all)
                  if ((n.readCount ?? 0) > 0) n,
              ]..sort((a, b) => b.readCount!.compareTo(a.readCount!)))
              .take(3)
              .toList()
        : const <NewsItem>[];

    return Column(
      children: [
        SafeArea(bottom: false, child: BackHeader(title: t.newsTitle)),
        Expanded(
          child: state.loading
              ? SkeletonList(itemCount: 4, itemHeight: context.rs(120))
              : state.failure != null
              ? OfflineAwareError(
                  key: const ValueKey('news-error'),
                  offlineTitle: t.stateErrorTitle,
                  onRetry: cubit.load,
                  fallback: AppErrorState(
                    title: t.stateErrorTitle,
                    message: t.stateErrorBody,
                    retryLabel: t.stateRetry,
                    onRetry: cubit.load,
                  ),
                )
              : RefreshIndicator(
                  onRefresh: cubit.load,
                  // Mockup (News board): the newest article as a dark hero
                  // card, then the rest as compact rows (text + thumbnail),
                  // two columns when the real pane is wide. The board's
                  // category chips / most-read / read-time need data the
                  // news payload does not carry, so they are not shown.
                  child: LayoutBuilder(
                    builder: (context, box) {
                      // Medium windows and up (Duo inner, Fold, iPad): two
                      // columns, a side-by-side hero, and the whole list
                      // capped at a readable width so nothing stretches.
                      final wide = box.maxWidth >= 600;
                      final cols = wide ? 2 : 1;
                      final side = wide
                          ? math.max(
                              context.rs(16),
                              (box.maxWidth - _kNewsListMaxWidth) / 2,
                            )
                          : context.rs(16);
                      final rest = items.skip(1).toList();
                      Widget row(int i) => _NewsRow(
                        item: rest[i],
                        lang: lang,
                        onTap: () =>
                            _openArticle(context, rest[i], lang, items),
                      );
                      return ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        // Board `.scroll` padding-top 104: 6px under the
                        // 98px header.
                        padding: EdgeInsetsDirectional.fromSTEB(
                          side,
                          context.rs(6),
                          side,
                          context.rs(110),
                        ),
                        children: [
                          if (categories.isNotEmpty) ...[
                            NewsCategoryChips(
                              allLabel: t.newsForYou,
                              categories: categories,
                              selected: selected,
                              onSelected: (c) => setState(() => _category = c),
                            ),
                            SizedBox(height: context.rs(14)),
                          ],
                          if (items.isEmpty)
                            AppEmptyState(
                              icon: Icons.newspaper_outlined,
                              title: t.newsEmpty,
                              message: t.newsSubtitle,
                              compact: true,
                            )
                          else ...[
                            _NewsHero(
                              item: items.first,
                              lang: lang,
                              wide: wide,
                              onTap: () => _openArticle(
                                context,
                                items.first,
                                lang,
                                items,
                              ),
                            ),
                            if (mostRead.isNotEmpty) ...[
                              SizedBox(height: context.rs(14)),
                              NewsMostRead(
                                title: t.newsMostRead,
                                items: mostRead,
                                lang: lang,
                                onTap: (n) =>
                                    _openArticle(context, n, lang, items),
                              ),
                            ],
                            if (rest.isNotEmpty) ...[
                              Padding(
                                padding: EdgeInsetsDirectional.fromSTEB(
                                  context.rs(4),
                                  context.rs(22),
                                  context.rs(4),
                                  context.rs(10),
                                ),
                                child: Text(
                                  categories.isEmpty
                                      ? t.newsLatest
                                      : (selected ?? t.newsForYou),
                                  style: TextStyle(
                                    fontSize: context.rf(TypeScale.title),
                                    fontWeight: FontWeight.w700,
                                    color: scheme.onSurface,
                                  ),
                                ),
                              ),
                              for (
                                var r = 0;
                                r < (rest.length + cols - 1) ~/ cols;
                                r++
                              )
                                Padding(
                                  padding: EdgeInsets.only(
                                    bottom: context.rs(cols == 1 ? 0 : 10),
                                  ),
                                  child: cols == 1
                                      ? row(r)
                                      : IntrinsicHeight(
                                          child: Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.stretch,
                                            children: [
                                              for (
                                                var k = 0;
                                                k < cols;
                                                k++
                                              ) ...[
                                                if (k > 0)
                                                  SizedBox(
                                                    width: context.rs(10),
                                                  ),
                                                Expanded(
                                                  child:
                                                      r * cols + k < rest.length
                                                      ? row(r * cols + k)
                                                      : const SizedBox.shrink(),
                                                ),
                                              ],
                                            ],
                                          ),
                                        ),
                                ),
                            ],
                          ],
                        ],
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }

  void _openArticle(
    BuildContext context,
    NewsItem n,
    String lang, [
    List<NewsItem> list = const [],
  ]) {
    final i = list.indexOf(n);
    final next = i >= 0 && i + 1 < list.length ? list[i + 1] : null;
    final page = newsArticleOpensAsPage(context);
    Widget article(BuildContext routeContext) => _ArticleSheet(
          item: n,
          lang: lang,
          next: next,
          page: page,
          // "Next" swaps this article for the next one's.
          onNext: next == null
              ? null
              : () {
                  Navigator.of(routeContext).pop();
                  _openArticle(context, next, lang, list);
                },
        );
    // Phones (NewsArticle board): a full page over the tab bar.
    if (page) {
      Navigator.of(context, rootNavigator: true).push(MaterialPageRoute<void>(
        builder: (routeContext) => Scaffold(body: article(routeContext)),
      ));
      return;
    }
    showHeroBottomSheet<void>(context, builder: article);
  }
}

/// Whether a news article opens as a full page (phones, width < 600)
/// instead of a sheet (iPad, Fold, Duo).
bool newsArticleOpensAsPage(BuildContext context) =>
    opensAsPhonePage(context);

/// Whether an article sheet of [size] lays the art beside the text (a
/// landscape sheet at least 720 wide) instead of above it. Phone pages
/// never do.
bool newsArticleSideBySide(Size size, {required bool page}) =>
    !page && size.width >= 720 && size.width > size.height;

/// Article date in the reader's language ("20 أكتوبر" / "Oct 20"); an
/// article from the last 24 hours reads relative («قبل ساعتين», News
/// board).
String? _newsDate(NewsItem n, String lang) {
  final d = n.createdDate;
  if (d == null) return null;
  final ago = newsAgo(d, DateTime.now(), lang);
  if (ago != null) return ago;
  // Western digits like the rest of the app and the mockup ("20 أكتوبر");
  // intl's `ar` would print Arabic-Indic digits.
  return lang == 'ar'
      ? '${d.day} ${formatDate(d, DatePatterns.month, 'ar')}'
      : formatDate(d, DatePatterns.monthDay, lang);
}

/// «قبل ساعتين» / «2 hours ago» for an article published less than a day
/// before [now]; null when older (or dated in the future), so the caller
/// prints the date instead. Western digits like the rest of the app.
String? newsAgo(DateTime published, DateTime now, String lang) {
  final diff = now.difference(published);
  if (diff.isNegative || diff >= const Duration(hours: 24)) return null;
  final ar = lang == 'ar';
  if (diff.inMinutes < 1) return ar ? 'الآن' : 'just now';
  String arabic(int n, String one, String two, String few, String many) =>
      switch (n) {
        1 => 'قبل $one',
        2 => 'قبل $two',
        <= 10 => 'قبل $n $few',
        _ => 'قبل $n $many',
      };
  if (diff.inHours < 1) {
    final m = diff.inMinutes;
    return ar
        ? arabic(m, 'دقيقة', 'دقيقتين', 'دقائق', 'دقيقة')
        : (m == 1 ? '1 minute ago' : '$m minutes ago');
  }
  final h = diff.inHours;
  return ar
      ? arabic(h, 'ساعة', 'ساعتين', 'ساعات', 'ساعة')
      : (h == 1 ? '1 hour ago' : '$h hours ago');
}

/// Reading time of an article body (CKEditor HTML) at ~200 words a
/// minute, at least one minute; null when there is no body text.
int? newsReadMinutes(String html) {
  final text = html
      .replaceAll(RegExp(r'<[^>]+>'), ' ')
      .replaceAll(RegExp(r'&[a-z#0-9]+;'), ' ')
      .trim();
  if (text.isEmpty) return null;
  final words = text.split(RegExp(r'\s+')).length;
  return (words / 200).ceil().clamp(1, 999);
}

/// The news list's content width on wide windows (iPad landscape): the
/// hero and the two row columns never run edge to edge.
const _kNewsListMaxWidth = 960.0;

/// Mockup hero: the newest article on a dark stage, title in white over a
/// bottom scrim. Height follows the content, never a fixed box around text.
final class _NewsHero extends StatelessWidget {
  const _NewsHero({
    required this.item,
    required this.lang,
    required this.onTap,
    this.wide = false,
  });

  final NewsItem item;
  final String lang;
  final VoidCallback onTap;

  /// Medium windows and up: the art on the start side, the text beside
  /// it — a fixed-height stage, never a 190pt strip stretched edge to edge.
  final bool wide;

  @override
  Widget build(BuildContext context) {
    // Mockup: «إطلاق · قبل ساعتين» — category (when the API sends one)
    // before the date.
    final date = [?item.category(lang), ?_newsDate(item, lang)].join(' · ');
    // Board third line «4 دقائق قراءة» — when the list row carries the
    // body (photo counts are not in the news payload).
    final minutes = newsReadMinutes(item.content(lang));
    final t = AppLocalizations.of(context);
    Widget art(double height) => SizedBox(
      height: height,
      child: AppMedia(kind: MediaKind.newsCover, url: item.image, decodeWidth: wide ? 520 : 720),
    );
    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (date.isNotEmpty)
          Text(
            date,
            style: TextStyle(
              fontSize: context.rf(TypeScale.small),
              fontWeight: FontWeight.w700,
              color: MediaInk.onMediaStrong,
            ),
          ),
        SizedBox(height: context.rs(4)),
        Text(
          item.title(lang),
          maxLines: context.lines(3),
          overflow: context.clip,
          style: TextStyle(
            fontSize: context.rf(TypeScale.display),
            fontWeight: FontWeight.w700,
            height: 1.35,
            color: MediaInk.onMedia,
          ),
        ),
        if (minutes != null) ...[
          SizedBox(height: context.rs(6)),
          Text(
            t.newsReadTime(minutes),
            style: TextStyle(
              fontSize: context.rf(TypeScale.small),
              color: MediaInk.onMediaStrong,
            ),
          ),
        ],
      ],
    );
    return Semantics(
      button: true,
      child: Pressable(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: ClipRRect(
            borderRadius: Corners.sheet,
            child: Container(
              key: const ValueKey('news-hero'),
              color: MediaInk.photoDark,
              // News board: the art on the upper stage (the sedan centred
              // when there is no photo), the category · date and headline
              // below it — the headline never sits on the car. Wide: the
              // art on the start side, the text beside it, centred.
              child: wide
                  ? Row(
                      children: [
                        Expanded(flex: 6, child: art(context.rs(220))),
                        Expanded(
                          flex: 5,
                          child: Padding(
                            padding: EdgeInsetsDirectional.fromSTEB(
                              context.rs(8),
                              context.rs(18),
                              context.rs(22),
                              context.rs(18),
                            ),
                            child: text,
                          ),
                        ),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        art(context.rs(190)),
                        Padding(
                          padding: EdgeInsetsDirectional.fromSTEB(
                            context.rs(18),
                            context.rs(14),
                            context.rs(18),
                            context.rs(18),
                          ),
                          child: text,
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Mockup "لك" row: date, title on the start side, thumbnail at the end.
final class _NewsRow extends StatelessWidget {
  const _NewsRow({required this.item, required this.lang, required this.onTap});

  final NewsItem item;
  final String lang;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // Mockup «لك» list: plain rows with a hairline on top — the category
    // (or the date) in brand ink, the title, then the thumbnail.
    final tag = item.category(lang) ?? _newsDate(item, lang);
    final minutes = newsReadMinutes(item.content(lang));
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.symmetric(vertical: context.rs(12)),
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: scheme.outline)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (tag != null) ...[
                      Text(
                        tag,
                        style: TextStyle(
                          fontSize: context.rf(TypeScale.small),
                          fontWeight: FontWeight.w700,
                          color: scheme.primary,
                        ),
                      ),
                      SizedBox(height: context.rs(4)),
                    ],
                    Text(
                      item.title(lang),
                      maxLines: context.lines(3),
                      overflow: context.clip,
                      style: TextStyle(
                        fontSize: context.rf(TypeScale.bodyLarge),
                        fontWeight: FontWeight.w700,
                        height: 1.45,
                      ),
                    ),
                    // Board «لك» rows: «دقيقتان قراءة» under the title.
                    if (minutes != null) ...[
                      SizedBox(height: context.rs(4)),
                      Text(
                        AppLocalizations.of(context).newsReadTime(minutes),
                        style: TextStyle(
                          fontSize: context.rf(TypeScale.small),
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              SizedBox(width: context.rs(12)),
              ClipRRect(
                borderRadius: Corners.media,
                child: SizedBox(
                  width: context.rs(96),
                  height: context.rs(84),
                  child: AppMedia(kind: MediaKind.newsCover, url: item.image, decodeWidth: 120),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The article text sizes «Aa» steps through: 100% → 115% → 130% → 100%.
double nextArticleScale(double current) => switch (current) {
  < 1.1 => 1.15,
  < 1.25 => 1.3,
  _ => 1,
};

final class _ArticleSheet extends StatefulWidget {
  const _ArticleSheet({
    required this.item,
    required this.lang,
    this.next,
    this.onNext,
    this.page = false,
  });

  final NewsItem item;
  final String lang;

  /// Shown as a full page (phones): the photo runs under the status bar
  /// with a back button on it instead of the grabber.
  final bool page;

  /// The following article in the list ("التالي: …" bar), if any.
  final NewsItem? next;
  final VoidCallback? onNext;

  @override
  State<_ArticleSheet> createState() => _ArticleSheetState();
}

final class _ArticleSheetState extends State<_ArticleSheet> {
  NewsItem? _detail;
  bool _loading = false;

  /// «Aa»: the article's own text size, on top of the system text scale.
  double _scale = 1;

  void _cycleScale() => setState(() => _scale = nextArticleScale(_scale));

  NewsItem get item => _detail ?? widget.item;
  String get lang => widget.lang;

  @override
  void initState() {
    super.initState();
    // The list rows don't carry the body — fetch the full article by slug
    // exactly like the website's /news/[slug].
    final slug = widget.item.slug;
    if (widget.item.content(lang).trim().isEmpty && (slug ?? '').isNotEmpty) {
      _loading = true;
      ContentRepository(sl<ApiClient>()).newsDetail(slug!).then((d) {
        if (!mounted) return;
        setState(() {
          _detail = d;
          _loading = false;
        });
      });
    }
  }

  /// The body is CKEditor HTML — strip it into readable paragraphs.
  static List<String> _paragraphs(String html) {
    var s = html
        .replaceAll(RegExp(r'<\s*br\s*/?>', caseSensitive: false), '\n')
        .replaceAll(
          RegExp(r'</\s*(p|div|h[1-6]|li|tr)\s*>', caseSensitive: false),
          '\n',
        )
        .replaceAll(RegExp(r'<\s*li[^>]*>', caseSensitive: false), '• ')
        .replaceAll(RegExp(r'<[^>]+>'), '');
    s = s
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'");
    return s
        .split(RegExp(r'\n+'))
        .map((p) => p.trim())
        .where((p) => p.isNotEmpty)
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final paragraphs = _paragraphs(item.content(lang));
    final date = _newsDate(item, lang);
    // Read time from the real body (~200 words a minute); hidden until the
    // body has loaded.
    final minutes = newsReadMinutes(paragraphs.join(' '));
    // NewsArticle board: «إطلاق · 25 أكتوبر · 4 دقائق قراءة».
    final meta = [
      ?item.category(lang),
      ?date,
      if (minutes != null) t.newsReadTime(minutes),
    ].join(' · ');
    final next = widget.next;

    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (meta.isNotEmpty) ...[
          Text(
            meta,
            style: TextStyle(
              fontSize: context.rf(TypeScale.small),
              fontWeight: FontWeight.w700,
              color: scheme.primary,
            ),
          ),
          SizedBox(height: context.rs(8)),
        ],
        Text(
          item.title(lang),
          style: TextStyle(
            // Board NewsArticle: 26 on 1.35.
            fontSize: context.rf(26) * _scale,
            fontWeight: FontWeight.w700,
            height: 1.35,
          ),
        ),
        SizedBox(height: context.rs(14)),
        if (_loading)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(
              child: CircularProgressIndicator(),
            ),
          )
        else if (paragraphs.isEmpty &&
            item.excerpt(lang).isNotEmpty)
          _para(context, item.excerpt(lang), lead: true)
        else
          for (final (i, p) in paragraphs.indexed)
            _para(context, p, lead: i == 0),
      ],
    );
    // Mockup NewsArticle: one pill — «Aa» (text size) at the start, then
    // «التالي: …» and its arrow when there is a next article.
    final pill = Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        context.rs(16),
        0,
        context.rs(16),
        context.rs(12),
      ),
      child: Material(
        color: scheme.surface,
        borderRadius: Corners.pill,
        clipBehavior: Clip.antiAlias,
        child: Row(
          children: [
            Semantics(
              button: true,
              label: t.newsTextSize,
              value: '${(_scale * 100).round()}%',
              excludeSemantics: true,
              child: InkWell(
                onTap: _cycleScale,
                child: SizedBox(
                  width: 56,
                  height: 56,
                  child: Center(
                    child: Text(
                      'Aa',
                      style: TextStyle(
                        fontSize: context.rf(TypeScale.bodyLarge),
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurface,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            // Share the article's website page (WhatsApp, Messages…); the
            // button's own context anchors the iPad popover.
            Builder(
              builder: (button) => IconButton(
                key: const ValueKey('news-share'),
                tooltip: t.hShare,
                style: IconButton.styleFrom(
                  minimumSize: const Size(56, 56),
                ),
                onPressed: () => shareLink(
                  button,
                  title: item.title(lang),
                  url: newsArticleUrl(
                    context.read<ThemeCubit>().state.brandKey,
                    item.slug,
                  ),
                ),
                icon: Icon(
                  Icons.ios_share_rounded,
                  size: IconSizes.m,
                  color: scheme.onSurface,
                ),
              ),
            ),
            if (next != null && widget.onNext != null)
              Expanded(
                child: InkWell(
                  onTap: widget.onNext,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 56),
                    child: Padding(
                      padding: EdgeInsetsDirectional.only(
                        end: context.rs(20),
                        top: context.rs(10),
                        bottom: context.rs(10),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              t.newsNext(next.title(lang)),
                              maxLines: context.lines(2),
                              overflow: context.clip,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: context.rf(TypeScale.label),
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                          SizedBox(width: context.rs(8)),
                          Icon(
                            Icons.chevron_right_rounded,
                            size: 22,
                            color: scheme.onSurface,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              )
            else
              const Spacer(),
          ],
        ),
      ),
    );
    const handle = Positioned(
      top: 8,
      left: 0,
      right: 0,
      child: Center(child: SheetHandle()),
    );

    // Mockup (NewsArticle board): photo on a dark stage, the reading panel
    // rising over it with a 26pt top radius, "next article" bar at the end.
    return Material(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, box) {
            // A landscape sheet (iPad, Duo / Fold landscape, a phone on its
            // side): the art on the start side, the headline and the body
            // beside it, starting at the top of the sheet.
            if (newsArticleSideBySide(box.biggest, page: widget.page)) {
              return Stack(
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        flex: 5,
                        child: ClipRRect(
                          key: const ValueKey('news-article-stage'),
                          borderRadius: const BorderRadiusDirectional.only(
                            topStart: Radius.circular(20),
                          ),
                          child: ColoredBox(
                            color: MediaInk.photoDark,
                            child: AppMedia(kind: MediaKind.newsCover, url: item.image, decodeWidth: 560),
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 6,
                        child: Column(
                          children: [
                            Expanded(
                              child: ListView(
                                padding: EdgeInsetsDirectional.fromSTEB(
                                  context.rs(28),
                                  context.rs(30),
                                  context.rs(28),
                                  context.rs(16),
                                ),
                                children: [
                                  Center(
                                    child: ConstrainedBox(
                                      constraints: const BoxConstraints(
                                        maxWidth: ReadableWidth.text,
                                      ),
                                      child: body,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            pill,
                          ],
                        ),
                      ),
                    ],
                  ),
                  handle,
                ],
              );
            }
            // Wide portrait sheets (Duo inner, Fold, iPad portrait): the
            // stage is capped at 30% of the sheet and the stand-in car at
            // 360pt, so the headline and the body start above the fold.
            // Phone pages keep the board's 252pt stage and 70% car.
            final stage = widget.page
                ? context.rs(252)
                : math.min(context.rs(252), box.maxHeight * 0.3);
            return Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: EdgeInsets.only(bottom: context.rs(16)),
                    children: [
                      Stack(
                        children: [
                          ClipRRect(
                            key: const ValueKey('news-article-stage'),
                            borderRadius: BorderRadius.vertical(
                              top: Radius.circular(widget.page ? 0 : 20),
                            ),
                            child: ColoredBox(
                              color: MediaInk.photoDark,
                              child: Padding(
                                // Page: the dark stage runs up under the
                                // status bar.
                                padding: EdgeInsets.only(
                                  top: widget.page
                                      ? MediaQuery.paddingOf(context).top
                                      : 0,
                                ),
                                // NewsArticle board: a 252 pt stage under
                                // the status bar, the stand-in sedan ~70%
                                // wide (the panel then starts at ~274).
                                child: SizedBox(
                                  height: stage,
                                  child: AppMedia(kind: MediaKind.newsCover, url: item.image, decodeWidth: 640),
                                ),
                              ),
                            ),
                          ),
                          if (widget.page)
                            PositionedDirectional(
                              top: MediaQuery.paddingOf(context).top +
                                  context.rs(8),
                              start: context.rs(16),
                              child: BackDisc(
                                glass: true,
                                onTap: () => Navigator.of(context).maybePop(),
                              ),
                            )
                          else
                            handle,
                        ],
                      ),
                      Transform.translate(
                        offset: const Offset(0, -26),
                        child: Container(
                          padding: EdgeInsetsDirectional.fromSTEB(
                            context.rs(20),
                            context.rs(22),
                            context.rs(20),
                            0,
                          ),
                          decoration: BoxDecoration(
                            color: Theme.of(context).scaffoldBackgroundColor,
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(26),
                            ),
                          ),
                          child: Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: ReadableWidth.text),
                              child: body,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                pill,
              ],
            );
          },
        ),
      ),
    );
  }

  /// First paragraph reads as the lead (full ink), the rest muted.
  Widget _para(BuildContext context, String p, {required bool lead}) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.only(bottom: context.rs(14)),
      child: Text(
        p,
        style: TextStyle(
          // Board NewsArticle: 17 on 1.9.
          fontSize: context.rf(TypeScale.title) * _scale,
          height: 1.9,
          color: lead ? scheme.onSurface : scheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

/// Mockup News chips: «لك» (everything) then the API's categories; 44px
/// pills, the selected one filled with ink.
final class NewsCategoryChips extends StatelessWidget {
  const NewsCategoryChips({
    super.key,
    required this.allLabel,
    required this.categories,
    required this.selected,
    required this.onSelected,
  });

  final String allLabel;
  final List<String> categories;
  final String? selected;
  final ValueChanged<String?> onSelected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    Widget chip(String label, String? value) {
      final on = value == selected;
      return Padding(
        padding: const EdgeInsetsDirectional.only(end: 8),
        child: Semantics(
          button: true,
          selected: on,
          child: Material(
            color: on ? scheme.onSurface : scheme.surface,
            shape: StadiumBorder(
              side: BorderSide(color: on ? scheme.onSurface : scheme.outline),
            ),
            child: InkWell(
              customBorder: const StadiumBorder(),
              onTap: () => onSelected(value),
              child: Container(
                constraints: const BoxConstraints(minHeight: 44),
                padding: const EdgeInsets.symmetric(horizontal: 14),
                alignment: Alignment.center,
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: TypeScale.body,
                    fontWeight: on ? FontWeight.w700 : FontWeight.w400,
                    color: on ? scheme.surface : scheme.onSurface,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          chip(allLabel, null),
          for (final c in categories) chip(c, c),
        ],
      ),
    );
  }
}

/// Mockup «الأكثر قراءة»: a card with up to three ranked titles.
final class NewsMostRead extends StatelessWidget {
  const NewsMostRead({
    super.key,
    required this.title,
    required this.items,
    required this.lang,
    required this.onTap,
  });

  final String title;
  final List<NewsItem> items;
  final String lang;
  final ValueChanged<NewsItem> onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 16, 8),
      decoration: softCardDecoration(context, radius: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 12, bottom: 2),
            child: Semantics(
              header: true,
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: TypeScale.title,
                  height: 1.45,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          for (final (i, n) in items.indexed)
            InkWell(
              onTap: () => onTap(n),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 44),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 22,
                        child: Text(
                          '${i + 1}',
                          style: TextStyle(
                            fontSize: 26,
                            height: 1,
                            fontWeight: FontWeight.w700,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          n.title(lang),
                          style: const TextStyle(
                            fontSize: TypeScale.label,
                            height: 1.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
