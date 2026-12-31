import '../../shared/layout/text_lines.dart';
import 'dart:math' as math;

import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import '../../core/theme/theme_factory.dart' show kAppFontFamily;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:go_router/go_router.dart';
import '../../app/router/routes.dart';

import '../../core/di/injector.dart';
import '../../core/network/api_client.dart';
import '../../core/utils/responsive.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/navigation/sheet_routes.dart';
import '../../shared/widgets/app_dropdown.dart';
import '../../shared/layout/wide_split.dart';
import '../../shared/widgets/back_header.dart';
import '../../shared/widgets/app_states.dart';
import '../auth/bloc/auth_bloc.dart';
import '../complaints/complaints_section.dart';
import '../home/presentation/widgets/home_bits.dart';
import '../settings/bloc/locale_cubit.dart';
import 'content_models.dart';
import 'content_repository.dart';
import 'contact_socials_row.dart';
import '../../shared/widgets/chat_bubble_icon.dart';
import '../../shared/widgets/whatsapp_icon.dart';
import '../../shared/widgets/copyable_value.dart';
import '../../core/format/app_dates.dart';
import '../../core/design/tokens.dart';
import '../../shared/contact/contact_links.dart';

/// Contact — the website's /contact: branch picker (فرع الخبر / فرع الدمام
/// from InvSites), open-in-maps, per-branch info tiles and the message form.
final class ContactScreen extends StatelessWidget {
  const ContactScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => _ContactCubit(ContentRepository(sl<ApiClient>())),
      child: const _ContactView(),
    );
  }
}

enum _SendPhase { idle, busy, done, failed }

final class _ContactState extends Equatable {
  const _ContactState({
    this.loading = true,
    this.page = const ContactPage(),
    this.branchIndex = 0,
    this.subjectId,
    this.phase = _SendPhase.idle,
    this.error = false,
  });

  final bool loading;
  final ContactPage page;

  final int branchIndex;
  final int? subjectId;
  final _SendPhase phase;
  final bool error;

  ContactBranch? get branch => page.branches.elementAtOrNull(branchIndex);

  _ContactState copyWith({
    bool? loading,
    ContactPage? page,
    int? branchIndex,
    int? Function()? subjectId,
    _SendPhase? phase,
    bool? error,
  }) =>
      _ContactState(
        loading: loading ?? this.loading,
        page: page ?? this.page,
        branchIndex: branchIndex ?? this.branchIndex,
        subjectId: subjectId == null ? this.subjectId : subjectId(),
        phase: phase ?? this.phase,
        error: error ?? this.error,
      );

  @override
  List<Object?> get props =>
      [loading, page, branchIndex, subjectId, phase, error];
}

final class _ContactCubit extends Cubit<_ContactState> {
  _ContactCubit(this._repo) : super(const _ContactState()) {
    final user = sl<AuthBloc>().state.user;
    name.text = user?.displayName('ar') ?? '';
    phone.text = user?.phone ?? '';
    email.text = user?.email ?? '';
    load();
  }

  final ContentRepository _repo;
  final name = TextEditingController();
  final phone = TextEditingController();
  final email = TextEditingController();
  final message = TextEditingController();

  Future<void> load() async {
    final page = await _repo.contact();
    if (isClosed) return;
    // "شكوى" is dropped from the message subjects — complaints have their
    // own dedicated flow (ComplaintsSection) on this same screen.
    final subjects = page.subjects
        .where((s) =>
            !(s.descriptionAr ?? '').contains('شكوى') &&
            !(s.descriptionEn ?? '').toLowerCase().contains('complaint'))
        .toList();
    final filtered = ContactPage(
      branches: page.branches,
      info: page.info,
      subjects: subjects,
      socials: page.socials,
    );
    emit(state.copyWith(
      loading: false,
      page: filtered,
      subjectId: () => subjects.firstOrNull?.id,
    ));
  }

  void selectBranch(int i) => emit(state.copyWith(branchIndex: i));
  void selectSubject(int? id) => emit(state.copyWith(subjectId: () => id));

  /// The website forces a Saudi mobile: strip 966/leading 0, force leading
  /// 5, 9 digits.
  static String normalizePhone(String raw) {
    var d = raw.replaceAll(RegExp(r'\D'), '');
    if (d.startsWith('966')) d = d.substring(3);
    if (d.startsWith('0')) d = d.substring(1);
    if (!d.startsWith('5')) d = '5$d';
    return d.length > 9 ? d.substring(0, 9) : d;
  }

  Future<void> send() async {
    final p = normalizePhone(phone.text);
    final ok = name.text.trim().isNotEmpty &&
        p.length == 9 &&
        message.text.trim().isNotEmpty &&
        state.subjectId != null;
    if (!ok) {
      emit(state.copyWith(error: true));
      return;
    }
    emit(state.copyWith(phase: _SendPhase.busy, error: false));
    final sent = await _repo.sendMessage(
      name: name.text.trim(),
      email: email.text.trim(),
      phone: p,
      subject: state.subjectId!,
      message: message.text.trim(),
    );
    if (isClosed) return;
    emit(state.copyWith(phase: sent ? _SendPhase.done : _SendPhase.failed));
  }

  @override
  Future<void> close() {
    for (final c in [name, phone, email, message]) {
      c.dispose();
    }
    return super.close();
  }
}

final class _ContactView extends StatelessWidget {
  const _ContactView();

  /// The unified customer-care line (same as the contact FAB).
  // The control panel may set them (REMOTE_CONFIG_SPEC §3.6).
  static String get _hotline => careHotline();
  static String get _waNumber => careWhatsApp();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final cubit = context.watch<_ContactCubit>();
    final state = cubit.state;
    final lang = context.watch<LocaleCubit>().state.languageCode;
    final scheme = Theme.of(context).colorScheme;

    // The hairline starts under the text, past the 44 pt icon tile.
    Widget group(List<Widget> rows) => Container(
          clipBehavior: Clip.antiAlias,
          decoration: softCardDecoration(context, radius: 20),
          child: Column(children: [
            for (final (i, r) in rows.indexed) ...[
              if (i > 0)
                Divider(
                    height: 1,
                    indent: context.rs(16) + 44 + context.rs(12),
                    endIndent: context.rs(16),
                    color: scheme.outlineVariant),
              r,
            ],
          ]),
        );

    // Contact row: a 44 pt icon tile, bold 14.5 pt title, 12 pt muted
    // caption (two lines at most), chevron.
    Widget actionRow({
      required Widget badge,
      required String title,
      String? caption,
      InlineSpan? captionSpan,
      required VoidCallback onTap,
      double minHeight = 68,
    }) =>
        Semantics(
          button: true,
          child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: minHeight),
              child: Padding(
                padding: EdgeInsets.symmetric(
                    horizontal: context.rs(16), vertical: context.rs(12)),
                child: Row(children: [
                  badge,
                  SizedBox(width: context.rs(12)),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(title,
                            maxLines: context.lines(1),
                            overflow: context.clip,
                            style: TextStyle(
                                fontSize: context.rf(14.5),
                                height: 1.35,
                                fontWeight: FontWeight.w700)),
                        if (caption != null || captionSpan != null) ...[
                          SizedBox(height: context.rs(2)),
                          Text.rich(captionSpan ?? TextSpan(text: caption),
                              maxLines: context.lines(2),
                              overflow: context.clip,
                              style: TextStyle(
                                  fontSize: context.rf(TypeScale.small),
                                  height: 1.4,
                                  color: scheme.onSurfaceVariant)),
                        ],
                      ],
                    ),
                  ),
                  SizedBox(width: context.rs(8)),
                  Icon(Icons.chevron_right_rounded,
                      size: IconSizes.m, color: scheme.onSurfaceVariant),
                ]),
              ),
            ),
          ),
        );

    // A 44 pt rounded icon tile: brand colours for call / WhatsApp, a soft
    // tile for the rest.
    Widget badge({required Color fill, required Widget child}) => Container(
          width: 44,
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: fill,
            borderRadius: Corners.media,
          ),
          child: child,
        );

    return Column(
      children: [
        SafeArea(bottom: false, child: BackHeader(title: t.contactTitle)),
        Expanded(
          child: Builder(builder: (context) {
            final actions = group([
                actionRow(
                  badge: badge(
                    fill: scheme.primary,
                    child: Icon(Icons.call_rounded,
                        size: 22, color: scheme.onPrimary),
                  ),
                  title: t.contactCallCenter,
                  // Owner rule: no open-now state and no hours — the hotline
                  // and the generic line only.
                  caption: '$_hotline · ${t.contactCallHours}',
                  onTap: () =>
                      callNumber(context, _hotline, whatsapp: _waNumber),
                ),
                actionRow(
                  // The WhatsApp logo on its brand green.
                  badge: badge(
                    fill: kWhatsAppGreen,
                    child: const WhatsAppIcon(size: 24),
                  ),
                  title: t.contactWhatsApp,
                  caption: t.contactWhatsAppSub,
                  onTap: () => openWhatsApp(context, _waNumber),
                ),
                actionRow(
                  badge: badge(
                    fill: scheme.primary.withValues(alpha: 0.1),
                    child: ChatBubbleIcon(size: 21, color: scheme.primary),
                  ),
                  title: t.contactFormTitle,
                  caption: t.contactFormSub,
                  onTap: () => _openForm(context, cubit),
                ),
              ]);
            final branches = [
              if (state.loading) ...[
                SizedBox(height: context.rs(14)),
                SkeletonList(itemCount: 2, itemHeight: context.rs(72)),
              ] else if (state.page.branches.isNotEmpty) ...[
                Padding(
                  padding: EdgeInsetsDirectional.fromSTEB(context.rs(4),
                      context.rs(22), context.rs(4), context.rs(8)),
                  child: Semantics(
                    header: true,
                    child: Text(t.contactBranchesShort,
                        style: TextStyle(
                            fontSize: context.rf(12.5),
                            fontWeight: FontWeight.w600,
                            color: scheme.onSurfaceVariant)),
                  ),
                ),
                group([
                  for (final (i, b) in state.page.branches.indexed)
                    actionRow(
                      minHeight: 64,
                      badge: badge(
                        fill: scheme.surfaceContainerHighest,
                        child: Icon(Icons.location_on_outlined,
                            size: 22, color: scheme.onSurface),
                      ),
                      title: b.name(lang),
                      onTap: () {
                        cubit.selectBranch(i);
                        _openBranch(context, cubit, lang);
                      },
                    ),
                ]),
              ],
            ];
            // Complaints — submit + tracker sheets.
            final complaints = [
              SizedBox(height: context.rs(20)),
              const ComplaintsSection(),
              // ContactPageDto.socials — the company's accounts, opened in
              // their own apps / the browser.
              if (state.page.socials.isNotEmpty) ...[
                SizedBox(height: context.rs(20)),
                ContactSocialsRow(socials: state.page.socials, lang: lang),
              ],
            ];
            // Wide windows: the ways to reach us and the complaints at
            // the start, the branches beside them.
            return WideSplit(
              padding: EdgeInsets.fromLTRB(context.rs(16), context.rs(8),
                  context.rs(16), context.rs(110)),
              start: [actions, ...complaints],
              end: branches,
              single: [actions, ...branches, ...complaints],
            );
          }),
        ),
      ],
    );
  }

  /// «أرسل رسالة»: the website's contact form in a sheet.
  static void _openForm(BuildContext context, _ContactCubit cubit) {
    showAppModalSheet<void>(
      context,
      builder: (_) => BlocProvider.value(
        value: cubit,
        child: const _MessageForm(),
      ),
    );
  }

  /// A branch: its contact lines (from the contact cycle) + open in maps.
  static void _openBranch(
      BuildContext context, _ContactCubit cubit, String lang) {
    showAppModalSheet<void>(
      context,
      builder: (_) => BlocProvider.value(
        value: cubit,
        child: Builder(builder: (context) {
          final t = AppLocalizations.of(context);
          final state = context.watch<_ContactCubit>().state;
          final scheme = Theme.of(context).colorScheme;
          final branch = state.branch;
          final rows = [
            for (final row in state.page.infoFor(branch?.branchId))
              if (row.value(lang).isNotEmpty) row,
          ];
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SheetHandle(),
                const SizedBox(height: 12),
                Text(branch?.name(lang) ?? '',
                    style: const TextStyle(
                        fontSize: TypeScale.title, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                for (final row in rows)
                  Builder(builder: (context) {
                    final value = row.value(lang).trim();
                    final digitsOnly =
                        RegExp(r'^[0-9+ ]{6,}$').hasMatch(value);
                    final icon = digitsOnly
                        ? Icons.phone_outlined
                        : _iconFor(row.title('en'));
                    final isPhone = icon == Icons.phone_outlined;
                    final isMail = icon == Icons.mail_outline_rounded;
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(icon, color: scheme.onSurfaceVariant),
                      title: Text(row.title(lang),
                          style: const TextStyle(
                              fontSize: TypeScale.body, fontWeight: FontWeight.w700)),
                      subtitle: Text(value,
                          textDirection:
                              isPhone || isMail ? TextDirection.ltr : null),
                      onTap: () {
                        if (isPhone) {
                          callNumber(context, value);
                        } else if (isMail) {
                          launchUrl(Uri.parse('mailto:$value'));
                        }
                      },
                      // Tap calls / mails; long-press copies the number.
                      onLongPress: value.isEmpty
                          ? null
                          : () => copyToClipboard(context,
                              value: value,
                              label: isPhone
                                  ? t.cpyPhone
                                  : row.title(lang)),
                    );
                  }),
                if (branch != null) ...[
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48)),
                    onPressed: () => launchUrl(branch.mapsUri(),
                        mode: LaunchMode.externalApplication),
                    icon: const Icon(Icons.map_outlined),
                    label: Text(t.contactOpenMaps),
                  ),
                ],
              ],
            ),
          );
        }),
      ),
    );
  }

  static IconData _iconFor(String label) {
    final l = label.toLowerCase();
    if (l.contains('mail')) return Icons.mail_outline_rounded;
    if (l.contains('whats')) return Icons.chat_outlined;
    if (l.contains('phone') || l.contains('mobile') || l.contains('رقم')) {
      return Icons.phone_outlined;
    }
    if (l.contains('address') || l.contains('location') || l.contains('showroom')) {
      return Icons.location_on_outlined;
    }
    if (l.contains('fax')) return Icons.print_outlined;
    return Icons.info_outline_rounded;
  }
}

/// The website's contact message form (subject, name, phone, email,
/// message), shown in a sheet from «أرسل رسالة».
final class _MessageForm extends StatelessWidget {
  const _MessageForm();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final cubit = context.watch<_ContactCubit>();
    final state = cubit.state;
    final lang = context.watch<LocaleCubit>().state.languageCode;
    final scheme = Theme.of(context).colorScheme;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 14, 20,
          28 + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SheetHandle(),
          const SizedBox(height: 12),
          Text(t.contactFormTitle,
              style: const TextStyle(fontSize: TypeScale.title, fontWeight: FontWeight.w700)),
          SizedBox(height: context.rs(12)),
            if (state.phase == _SendPhase.done)
              Container(
                padding: EdgeInsets.all(context.rs(16)),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest,
                  borderRadius: Corners.tile,
                  border: Border.all(
                      color: scheme.primary.withValues(alpha: 0.3)),
                ),
                child: Row(children: [
                  Icon(Icons.check_circle_rounded,
                      color: scheme.primary),
                  SizedBox(width: context.rs(10)),
                  Expanded(child: Text(t.contactSent)),
                ]),
              )
            else ...[
              if (state.page.subjects.isNotEmpty) ...[
                AppDropdown<int>(
                  label: t.contactSubject,
                  value: state.subjectId,
                  items: [
                    for (final s in state.page.subjects)
                      AppDropdownItem(
                          value: s.id, label: s.name(lang)),
                  ],
                  onChanged: cubit.selectSubject,
                ),
                SizedBox(height: context.rs(12)),
              ],
              TextField(
 autofillHints: const [AutofillHints.name],
                controller: cubit.name,
                decoration: InputDecoration(
                  labelText: t.formFullName,
                  border: OutlineInputBorder(
                      borderRadius: Corners.media),
                ),
              ),
              SizedBox(height: context.rs(12)),
              Row(children: [
                Expanded(
                  child: TextField(
 autofillHints: const [AutofillHints.telephoneNumber],
                    controller: cubit.phone,
                    keyboardType: TextInputType.phone,
                    textDirection: TextDirection.ltr,
                    decoration: InputDecoration(
                      labelText: t.formPhone,
                      prefixText: '+966 ',
                      border: OutlineInputBorder(
                          borderRadius: Corners.media),
                    ),
                  ),
                ),
              ]),
              SizedBox(height: context.rs(12)),
              TextField(
 autofillHints: const [AutofillHints.email],
                controller: cubit.email,
                keyboardType: TextInputType.emailAddress,
                textDirection: TextDirection.ltr,
                decoration: InputDecoration(
                  labelText: t.formEmailOptional,
                  border: OutlineInputBorder(
                      borderRadius: Corners.media),
                ),
              ),
              SizedBox(height: context.rs(12)),
              TextField(
                controller: cubit.message,
                maxLines: 4,
                maxLength: 4000,
                decoration: InputDecoration(
                  labelText: t.contactMessage,
                  counterText: '',
                  border: OutlineInputBorder(
                      borderRadius: Corners.media),
                ),
              ),
              SizedBox(height: context.rs(14)),
              if (state.phase == _SendPhase.failed || state.error)
                Padding(
                  padding: EdgeInsets.only(bottom: context.rs(10)),
                  child: Text(
                    state.error
                        ? t.formCheckFields
                        : t.offersSubmitFailed,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        color: scheme.error,
                        fontSize: context.rf(TypeScale.small)),
                  ),
                ),
              FilledButton(
                style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(44),
                    textStyle: TextStyle(fontFamily: kAppFontFamily, 
                        fontSize: context.rf(TypeScale.body),
                        fontWeight: FontWeight.w700)),
                onPressed: state.phase == _SendPhase.busy
                    ? null
                    : cubit.send,
                child: state.phase == _SendPhase.busy
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                            strokeWidth: 2.4))
                    : Text(t.commonSubmit),
              ),
            ],
        ],
      ),
    );
  }
}

/// «8 ص» / «8:30 م» for minutes from midnight (Western digits).
String workClock(int minutes, String lang) {
  final m = minutes % (24 * 60);
  final at = DateTime(2000, 1, 1, m ~/ 60, m % 60);
  return formatClock(at, lang);
}

/* ─────────── Header location icon → branches quick sheet ─────────── */

/// The header's location pin: lists the branches (from the contact cycle) —
/// tap one to open it in Google Maps. Mockup BranchesSheet(+Loading,
/// +Error): title + round close, a hint, one outlined card per branch
/// («الخرائط ↗» on the end), «كل طرق التواصل» under them.
void showBranchesSheet(BuildContext context) {
  showAppModalSheet<void>(
    context,
    // BranchesSheet board: a WHITE sheet (outlined white cards, grey
    // close disc).
    backgroundColor: Theme.of(context).colorScheme.surface,
    builder: (_) => const _BranchesSheet(),
  );
}

final class _BranchesSheet extends StatefulWidget {
  const _BranchesSheet();

  @override
  State<_BranchesSheet> createState() => _BranchesSheetState();
}

final class _BranchesSheetState extends State<_BranchesSheet> {
  late Future<ContactPage> _future = _load();

  Future<ContactPage> _load() => ContentRepository(sl<ApiClient>()).contact();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final lang = sl<LocaleCubit>().state.languageCode;
    return FutureBuilder<ContactPage>(
      future: _future,
      builder: (context, snap) {
        final branches = snap.data?.branches ?? const <ContactBranch>[];
        final loading = snap.connectionState != ConnectionState.done;
        // BranchesSheet board: 20 px sides, 34 px under the last row (the
        // home-indicator inset when the device has a larger one).
        return Padding(
            // Handle 10pt under the sheet top (its own margin).
            padding: EdgeInsets.fromLTRB(20, 0, 20,
                math.max(MediaQuery.paddingOf(context).bottom, 34)),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Center(child: SheetHandle()),
                const SizedBox(height: 8),
                Row(children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      container: true,
                      child: Text(t.contactBranches,
                          style: TextStyle(
                              fontSize: context.rf(TypeScale.title),
                              fontWeight: FontWeight.w700)),
                    ),
                  ),
                  const SheetCloseButton(),
                ]),
                if (loading)
                  Semantics(
                    label: t.brLoading,
                    liveRegion: true,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Column(children: [
                        for (var i = 0; i < 2; i++)
                          Container(
                            height: 60,
                            margin: const EdgeInsets.only(bottom: 8),
                            decoration: BoxDecoration(
                              color: scheme.onSurfaceVariant
                                  .withValues(alpha: 0.16),
                              borderRadius: Corners.card,
                            ),
                          ),
                      ]),
                    ),
                  )
                else if (branches.isEmpty)
                  Padding(
                    // BranchesSheetError board: the sheet top at ~581.
                    padding: const EdgeInsets.fromLTRB(12, 30, 12, 10),
                    child: Column(children: [
                      Icon(Icons.wifi_off_rounded,
                          size: 34, color: scheme.onSurfaceVariant),
                      const SizedBox(height: 8),
                      Semantics(
                        container: true,
                        liveRegion: true,
                        child: Text(t.brLoadFailed,
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: context.rf(TypeScale.bodyLarge))),
                      ),
                      const SizedBox(height: 19),
                      OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(44, 44),
                          backgroundColor: scheme.surface,
                          foregroundColor: scheme.onSurface,
                          side: BorderSide(color: scheme.outlineVariant),
                          // BranchesSheetError board: a 15pt bold label.
                          textStyle: TextStyle(
                            fontFamily: kAppFontFamily,
                            fontSize: context.rf(TypeScale.bodyLarge),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        onPressed: () => setState(() => _future = _load()),
                        child: Text(t.brRetry),
                      ),
                    ]),
                  )
                else ...[
                  const SizedBox(height: 6),
                  Text(t.brHint,
                      style: TextStyle(
                          fontSize: context.rf(TypeScale.small),
                          color: scheme.onSurfaceVariant)),
                  const SizedBox(height: 12),
                  for (final b in branches)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Material(
                        color: scheme.surface,
                        shape: RoundedRectangleBorder(
                          borderRadius: Corners.card,
                          side: BorderSide(color: scheme.outlineVariant),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () => launchUrl(b.mapsUri(),
                              mode: LaunchMode.externalApplication),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 60),
                            child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 14),
                              child: Row(children: [
                                Icon(Icons.location_on_outlined,
                                    color: scheme.primary, size: 22),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(b.name(lang),
                                      style: TextStyle(
                                          fontSize: context.rf(TypeScale.bodyLarge),
                                          fontWeight: FontWeight.w700)),
                                ),
                                Text(t.brMaps,
                                    style: TextStyle(
                                        fontSize: context.rf(TypeScale.small),
                                        color: scheme.onSurfaceVariant)),
                                const SizedBox(width: 4),
                                // Board: the arrow points up-right in
                                // Arabic too (not mirrored).
                                Directionality(
                                  textDirection: TextDirection.ltr,
                                  child: Icon(Icons.open_in_new_rounded,
                                      size: IconSizes.s,
                                      color: scheme.onSurfaceVariant),
                                ),
                              ]),
                            ),
                          ),
                        ),
                      ),
                    ),
                  Center(
                    child: TextButton(
                      style: TextButton.styleFrom(
                        minimumSize: const Size(44, 44),
                        foregroundColor: scheme.onSurface,
                        textStyle: TextStyle(
                            fontFamily: kAppFontFamily,
                            fontSize: context.rf(TypeScale.bodyLarge),
                            fontWeight: FontWeight.w700),
                      ),
                      onPressed: () {
                        Navigator.of(context).maybePop();
                        sl<GoRouter>().push(Routes.contact);
                      },
                      child: Text(t.brAllContact),
                    ),
                  ),
                ],
              ],
            ),
        );
      },
    );
  }
}
