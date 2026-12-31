import '../../shared/layout/text_lines.dart';
import '../../core/theme/app_palette.dart';
import 'package:flutter/material.dart';
import '../../shared/widgets/form_draft_scope.dart';
import '../../shared/layout/wide_split.dart';
import '../../shared/widgets/board_checkbox.dart';
import '../../shared/widgets/auth_text_field.dart' show authLineStrong;
import 'package:flutter_animate/flutter_animate.dart';
import '../../core/theme/theme_factory.dart' show kAppFontFamily;
import 'package:image_picker/image_picker.dart';

import '../../core/di/injector.dart';
import '../../core/network/api_client.dart';
import '../../core/utils/responsive.dart';
import '../../l10n/app_localizations.dart';
import '../auth/bloc/auth_bloc.dart';
import '../home/presentation/widgets/home_bits.dart' show softCardDecoration;
import '../settings/bloc/locale_cubit.dart';
import 'complaint_tracker_sheet.dart';
import 'complaints_models.dart';
import 'complaints_repository.dart';
import '../../shared/widgets/copyable_value.dart';
import '../../shared/widgets/upload_progress.dart';
import '../../shared/widgets/app_media.dart';
import '../../core/design/tokens.dart';
import '../../core/format/app_dates.dart';

/// Opens the "تقديم شكوى" sheet; when the success view's follow-up button
/// is tapped the sheet pops with 'track' and the tracker opens in place.
/// Mockup Complaints: a full page (back bar «ملاحظة أو شكوى», the form,
/// «ملاحظاتك السابقة», a pinned send button). Same entry point and result
/// as the old sheet, so callers are unchanged.
Future<void> showComplaintSubmitSheet(BuildContext context) async {
  final result = await Navigator.of(context, rootNavigator: true).push<String>(
    MaterialPageRoute<String>(
      builder: (_) => Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        // The sticky bar pays the bottom inset itself.
        body: const SafeArea(bottom: false, child: _SubmitSheetBody()),
      ),
    ),
  );
  if (result == 'track' && context.mounted) {
    await showComplaintTrackerSheet(context);
  }
}

enum _Phase { idle, busy, done, failed }

const int _maxPhotos = 6;
const int _maxBytes = 4 * 1024 * 1024; // 4 MB per photo

final class _SubmitSheetBody extends StatefulWidget {
  const _SubmitSheetBody();

  @override
  State<_SubmitSheetBody> createState() => _SubmitSheetBodyState();
}

final class _SubmitSheetBodyState extends State<_SubmitSheetBody> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _subject = TextEditingController();
  final _body = TextEditingController();

  /// r31 #34: the unsent complaint's local draft.
  final _draft = GlobalKey<FormDraftScopeState>();

  // Mockup Complaints: «الصيانة» is pre-selected, so the send button works
  // from the start; the customer can switch the type.
  String? _type = 'Maintenance';
  final List<ComplaintAttachmentDraft> _photos = [];
  bool _consent = false;

  /// Send tapped before the privacy consent was given: the consent row
  /// says so (the button stays enabled, like the board).
  bool _consentError = false;
  bool _fieldError = false;
  _Phase _phase = _Phase.idle;

  /// The photos' upload while it runs (backlog #69), else null.
  UploadProgress? _upload;
  String _reference = '';

  /// Contact fields show only when the profile can't supply name + phone.
  bool get _needsContactFields {
    final user = sl<AuthBloc>().state.user;
    // A failed validation reveals them so the customer can fix them.
    return user == null ||
        _fieldError ||
        (user.phone ?? '').trim().isEmpty ||
        _name.text.trim().isEmpty;
  }

  /// «ملاحظاتك السابقة»: the customer's earlier complaints (newest first).
  List<Complaint> _previous = const [];

  @override
  void initState() {
    super.initState();
    final user = sl<AuthBloc>().state.user;
    final lang = sl<LocaleCubit>().state.languageCode;
    _name.text = user?.displayName(lang) ?? '';
    _phone.text = user?.phone ?? '';
    _email.text = user?.email ?? '';
    _loadPrevious();
  }

  Future<void> _loadPrevious() async {
    final user = sl<AuthBloc>().state.user;
    final phone = (user?.phone ?? '').isNotEmpty
        ? ComplaintsRepository.normalizePhone(user!.phone!)
        : await ComplaintsRepository.storedPhone();
    final list = await ComplaintsRepository(
      sl<ApiClient>(),
    ).myComplaints(userId: user?.userId, phone: phone);
    if (!mounted || list == null) return;
    setState(() => _previous = list.take(3).toList());
  }

  Widget _previousList(AppLocalizations t) {
    final scheme = Theme.of(context).colorScheme;
    final lang = sl<LocaleCubit>().state.languageCode;
    String status(Complaint c) => switch (c.status) {
      'Solved' => t.cmpStatusSolved,
      'Updated' => t.cmpStatusUpdated,
      _ => t.cmpStatusNew,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsetsDirectional.only(
            start: context.rs(4),
            bottom: context.rs(8),
          ),
          child: Text(
            t.cmpPrevious,
            style: TextStyle(
              fontSize: context.rf(TypeScale.label),
              color: scheme.onSurfaceVariant,
            ),
          ),
        ),
        Container(
          clipBehavior: Clip.antiAlias,
          decoration: softCardDecoration(context, radius: 20),
          // Own ink layer: the row's press/hover ink stays inside the
          // rounded card instead of painting a square on the page.
          child: Material(
            type: MaterialType.transparency,
            child: Column(
              children: [
                for (final (i, c) in _previous.indexed) ...[
                  if (i > 0) const Divider(height: 0, thickness: 1, indent: 16),
                  InkWell(
                    onTap: () => showComplaintTrackerSheet(context),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 52),
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: context.rs(16),
                          vertical: context.rs(8),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Long-press copies the ticket number
                                  // (the row's tap opens the ticket).
                                  LongPressCopy(
                                    label: t.cpyTicketNo,
                                    value: c.ticketNo,
                                    child: Text(
                                      (c.subject ?? '').trim().isNotEmpty
                                          ? c.subject!.trim()
                                          : c.ticketNo,
                                      maxLines: context.lines(1),
                                      overflow: context.clip,
                                      style: TextStyle(
                                        fontSize:
                                            context.rf(TypeScale.bodyLarge),
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    [
                                      status(c),
                                      // Western digits, like the board («3 مايو»).
                                      if (c.createdDate != null)
                                        lang == 'ar'
                                            ? '${c.createdDate!.day} ${formatDate(c.createdDate!, DatePatterns.month, 'ar')}'
                                            : formatDate(c.createdDate!, DatePatterns.monthDay, lang),
                                    ].join(' · '),
                                    style: TextStyle(
                                      fontSize: context.rf(TypeScale.small),
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              Icons.chevron_right_rounded,
                              color: scheme.onSurfaceVariant,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _upload?.cancel();
    _upload?.dispose();
    for (final c in [_name, _phone, _email, _subject, _body]) {
      c.dispose();
    }
    super.dispose();
  }

  static String _mimeFor(String name) {
    final ext = name.contains('.') ? name.split('.').last.toLowerCase() : '';
    return switch (ext) {
      'png' => 'image/png',
      'webp' => 'image/webp',
      'gif' => 'image/gif',
      'heic' || 'heif' => 'image/heic',
      'bmp' => 'image/bmp',
      _ => 'image/jpeg',
    };
  }

  Future<void> _pickPhotos() async {
    final t = AppLocalizations.of(context);
    final picked = await ImagePicker().pickMultiImage(
      imageQuality: 70,
      maxWidth: 1600,
    );
    if (picked.isEmpty || !mounted) return;
    var oversize = false;
    for (final x in picked) {
      if (_photos.length >= _maxPhotos) break;
      final bytes = await x.readAsBytes();
      if (bytes.length > _maxBytes) {
        oversize = true;
        continue;
      }
      final name = x.name.isEmpty ? 'photo_${_photos.length}.jpg' : x.name;
      _photos.add(
        ComplaintAttachmentDraft(
          fileName: name,
          mime: _mimeFor(name),
          bytes: bytes,
        ),
      );
    }
    if (!mounted) return;
    setState(() {});
    if (oversize) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(t.cmpAttachHint)));
    }
  }

  Future<void> _submit() async {
    // Personal-data consent stays required before anything is sent.
    if (!_consent) {
      setState(() => _consentError = true);
      return;
    }
    final phone = ComplaintsRepository.normalizePhone(_phone.text);
    final valid =
        _type != null &&
        _name.text.trim().isNotEmpty &&
        phone.length == 9 &&
        _body.text.trim().isNotEmpty;
    if (!valid) {
      setState(() => _fieldError = true);
      return;
    }
    // Backlog #69: the photos travel in this one JSON body — its overall
    // progress shows above the CTA, with a cancel.
    final upload = _photos.isEmpty ? null : UploadProgress();
    setState(() {
      _phase = _Phase.busy;
      _fieldError = false;
      _upload = upload;
    });
    final user = sl<AuthBloc>().state.user;
    final (ok, reference) = await ComplaintsRepository(sl<ApiClient>()).submit(
      webUserId: user?.userId,
      customerName: _name.text.trim(),
      phone: phone,
      email: _email.text.trim(),
      complaintType: _type!,
      subject: _subject.text.trim(),
      body: _body.text.trim(),
      attachments: _photos,
      onSendProgress: upload?.onSend,
      cancelToken: upload?.cancelToken,
    );
    final cancelled = upload?.cancelled ?? false;
    if (!mounted) return;
    if (ok && !cancelled) await _draft.currentState?.sent();
    if (!mounted) return;
    _upload = null;
    upload?.dispose();
    setState(() {
      // A cancel is the person's choice: back to the form, no error.
      _phase = cancelled
          ? _Phase.idle
          : ok
          ? _Phase.done
          : _Phase.failed;
      _reference = reference ?? '';
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;

    final body = Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        children: [
          // Back · centred title · 44px spacer (mockup top bar, 8px under
          // the status bar like the other pushed pages).
          const SizedBox(height: 8),
          SizedBox(
            height: 44,
            child: Row(
              children: [
                const SizedBox(width: 8),
                Semantics(
                  button: true,
                  label: MaterialLocalizations.of(context).backButtonTooltip,
                  excludeSemantics: true,
                  child: Material(
                    color: scheme.surface,
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () => Navigator.of(context).pop(),
                      child: const SizedBox(
                        width: 44,
                        height: 44,
                        child: Icon(Icons.arrow_back_ios_new_rounded, size: 18),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    t.cmpBoardTitle,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: context.rf(TypeScale.title),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 52),
              ],
            ),
          ),
          Expanded(
            child: _phase == _Phase.done ? _successView(t) : _formView(t),
          ),
          if (_phase == _Phase.done)
            SizedBox(height: MediaQuery.paddingOf(context).bottom),
          // Mockup Complaints: a white sticky bar (hairline on top, 12
          // above the CTA, the 34px home-indicator band below it).
          if (_phase != _Phase.done)
            Container(
              decoration: BoxDecoration(
                color: scheme.surface,
                border: Border(top: BorderSide(color: scheme.outlineVariant)),
              ),
              padding: EdgeInsets.fromLTRB(
                context.rs(16),
                12,
                context.rs(16),
                MediaQuery.viewInsetsOf(context).bottom > 0
                    ? 12
                    : (MediaQuery.paddingOf(context).bottom > 34
                          ? MediaQuery.paddingOf(context).bottom
                          : 34),
              ),
              // Wide windows: the CTA keeps a readable width, centred.
              alignment: Alignment.topCenter,
              constraints: const BoxConstraints(minWidth: double.infinity),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Builder(
                builder: (context) {
                  final busy = _phase == _Phase.busy;
                  final upload = _upload;
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (busy && upload != null)
                        UploadProgressBar(
                          progress: upload,
                          onCancel: () => setState(upload.cancel),
                        ),
                      FilledButton(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                      textStyle: TextStyle(
                        fontFamily: kAppFontFamily,
                        fontSize: context.rf(TypeScale.title),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    onPressed: busy ? null : _submit,
                    child: busy
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(strokeWidth: 2.4),
                          )
                        : Text(t.cmpSendBoard),
                      ),
                    ],
                  );
                },
                ),
              ),
            ),
        ],
      ),
    );
    return FormDraftScope(
      key: _draft,
      form: 'complaint',
      fields: () => {
        'name': _name,
        'phone': _phone,
        'email': _email,
        'subject': _subject,
        'body': _body,
      },
      child: body,
    );
  }

  Widget _successView(AppLocalizations t) {
    final scheme = Theme.of(context).colorScheme;
    return ListView(
      padding: EdgeInsets.fromLTRB(
        context.rs(24),
        context.rs(30),
        context.rs(24),
        context.rs(24),
      ),
      children: [
        Center(
          child:
              Container(
                width: context.rs(88),
                height: context.rs(88),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.check_circle_rounded,
                  size: context.rs(52),
                  color: scheme.primary,
                ),
              ).animate().scale(
                duration: 380.ms,
                curve: Curves.easeOutBack,
                begin: const Offset(0.6, 0.6),
              ),
        ),
        SizedBox(height: context.rs(18)),
        Text(
          t.cmpSent,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: context.rf(18),
            fontWeight: FontWeight.w700,
          ),
        ),
        if (_reference.isNotEmpty) ...[
          SizedBox(height: context.rs(12)),
          Center(
            child: Container(
              // The copy button's 44 pt target sets the pill's height.
              padding: EdgeInsetsDirectional.fromSTEB(
                context.rs(16),
                context.rs(2),
                context.rs(4),
                context.rs(2),
              ),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHighest,
                borderRadius: Corners.control,
                border: Border.all(
                  color: scheme.primary.withValues(alpha: 0.3),
                ),
              ),
              child: CopyableValue(
                label: t.cpyComplaintNo,
                value: _reference,
                showLabel: false,
                textAlign: TextAlign.center,
                leading: '${t.cmpRef}:',
                leadingStyle: TextStyle(
                  fontSize: context.rf(TypeScale.small),
                  fontWeight: FontWeight.w400,
                  color: scheme.onSurfaceVariant,
                ),
                style: TextStyle(
                  fontSize: context.rf(TypeScale.body),
                  fontWeight: FontWeight.w700,
                  color: scheme.primary,
                ),
              ),
            ),
          ),
        ],
        SizedBox(height: context.rs(26)),
        FilledButton.icon(
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(44),
            textStyle: TextStyle(
              fontFamily: kAppFontFamily,
              fontSize: context.rf(TypeScale.body),
              fontWeight: FontWeight.w700,
            ),
          ),
          onPressed: () => Navigator.of(context).pop('track'),
          icon: const Icon(Icons.fact_check_outlined, size: 18),
          label: Text(t.cmpTrack),
        ),
      ],
    ).animate().fadeIn(duration: 240.ms);
  }

  Widget _formView(AppLocalizations t) {
    final scheme = Theme.of(context).colorScheme;
    final busy = _phase == _Phase.busy;
    final typeLabels = {
      'Sales': t.cmpTypeSales,
      'SpareParts': t.cmpTypeParts,
      'Maintenance': t.cmpTypeMaintenance,
      'Other': t.cmpTypeOther,
    };

    InputDecoration deco(String label, {String? hint}) => InputDecoration(
      labelText: label,
      hintText: hint,
      counterText: '',
      border: OutlineInputBorder(borderRadius: Corners.media),
    );

    // Wide windows: what happened (type, text, photos) at the start, the
    // earlier notes, contact and consent beside it; narrower, one column.
    return WideSplit(
      padding: EdgeInsets.fromLTRB(
        context.rs(20),
        context.rs(8),
        context.rs(20),
        context.rs(24),
      ),
      start: [
        // r31 #34: «تابع من حيث توقفت» when an unsent complaint is saved.
        DraftResumeSlot(
          padding: EdgeInsets.only(bottom: context.rs(Space.m)),
        ),
        // Mockup Complaints: intro, «النوع» chips, «ماذا حدث؟», a photo
        // row; the contact fields the endpoint needs follow (prefilled).
        Text(
          t.cmpBoardSub,
          style: TextStyle(
            fontSize: context.rf(TypeScale.label),
            height: 1.5,
            color: scheme.onSurfaceVariant,
          ),
        ),
        SizedBox(height: context.rs(16)),
        Text(
          t.cmpTypeLabel,
          style: TextStyle(
            fontSize: context.rf(TypeScale.label),
            color: scheme.onSurfaceVariant,
          ),
        ),
        SizedBox(height: context.rs(18)),
        Wrap(
          spacing: context.rs(8),
          runSpacing: context.rs(8),
          children: [
            for (final v in const [
              'Maintenance',
              'Sales',
              'SpareParts',
              'Other',
            ])
              Semantics(
                button: true,
                selected: _type == v,
                child: Material(
                  color: _type == v ? scheme.onSurface : scheme.surface,
                  shape: StadiumBorder(
                    side: BorderSide(
                      color: _type == v ? scheme.onSurface : scheme.outline,
                    ),
                  ),
                  child: InkWell(
                    customBorder: const StadiumBorder(),
                    onTap: busy ? null : () => setState(() => _type = v),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 44),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        child: Center(
                          widthFactor: 1,
                          child: Text(
                            typeLabels[v]!,
                            style: TextStyle(
                              fontSize: TypeScale.body,
                              fontWeight: _type == v
                                  ? FontWeight.w700
                                  : FontWeight.w400,
                              color: _type == v
                                  ? scheme.surface
                                  : scheme.onSurface,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        SizedBox(height: context.rs(16)),
        Text(
          t.cmpWhatHappened,
          style: TextStyle(
            fontSize: context.rf(TypeScale.label),
            fontWeight: FontWeight.w700,
            color: scheme.onSurfaceVariant,
          ),
        ),
        SizedBox(height: context.rs(6)),
        TextField(
          controller: _body,
          // Mockup: a 120px box that grows with the text.
          minLines: 4,
          maxLines: 8,
          textAlignVertical: TextAlignVertical.top,
          maxLength: 4000,
          decoration: InputDecoration(
            hintText: t.cmpBodyHintShort,
            counterText: '',
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: Corners.control,
              borderSide: BorderSide(color: authLineStrong(context)),
            ),
            border: OutlineInputBorder(borderRadius: Corners.media),
          ),
        ),
        SizedBox(height: context.rs(16)),
        // ── Photo attachments — mockup: one «أرفق صورة (اختياري)» row;
        // picked photos show as thumbnails under it. ──
        Semantics(
          button: true,
          child: Material(
            color: scheme.surface,
            borderRadius: Corners.card,
            child: InkWell(
              borderRadius: Corners.card,
              onTap: busy || _photos.length >= _maxPhotos ? null : _pickPhotos,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 52),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: context.rs(16),
                    vertical: context.rs(6),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.photo_camera_outlined,
                        size: IconSizes.l,
                        color: scheme.onSurfaceVariant,
                      ),
                      SizedBox(width: context.rs(12)),
                      Expanded(
                        child: Text(
                          t.cmpAttachBoard,
                          style: TextStyle(
                            fontSize: context.rf(TypeScale.bodyLarge),
                            height: 1.65,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        if (_photos.isNotEmpty) ...[
          SizedBox(height: context.rs(8)),
          Wrap(
            spacing: context.rs(8),
            runSpacing: context.rs(8),
            children: [
              for (final (i, p) in _photos.indexed)
                SizedBox(
                  width: context.rs(72),
                  height: context.rs(72),
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: AppMedia.image(
                          kind: MediaKind.photo,
                          image: MemoryImage(p.bytes),
                          framed: true,
                          radius: Radii.media,
                          decodeWidth: context.rs(72),
                        ),
                      ),
                      PositionedDirectional(
                        top: 0,
                        end: 0,
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: busy
                              ? null
                              : () => setState(() => _photos.removeAt(i)),
                          // Generous hit area around the small visual badge.
                          child: SizedBox(
                            width: 36,
                            height: 36,
                            child: Center(
                              child: Container(
                                width: 22,
                                height: 22,
                                decoration: BoxDecoration(
                                  color: MediaInk.scrim.withValues(alpha: 0.55),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.close_rounded,
                                  size: 13,
                                  color: MediaInk.onMedia,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          SizedBox(height: context.rs(6)),
          Text(
            t.cmpAttachHint,
            style: TextStyle(
              fontSize: context.rf(TypeScale.micro),
              height: 1.4,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
      end: [
        // Mockup: «ملاحظاتك السابقة» right under the photo row.
        if (_previous.isNotEmpty) ...[
          SizedBox(height: context.rs(16)),
          _previousList(t),
        ],
        SizedBox(height: context.rs(16)),
        // The complaint endpoint needs name + phone: a signed-in user's
        // come from the profile and stay hidden (board); guests, or an
        // account missing them, fill them in here.
        if (_needsContactFields) ...[
          TextField(controller: _name, decoration: deco(t.cmpName)),
          SizedBox(height: context.rs(12)),
          TextField(
            autofillHints: const [AutofillHints.telephoneNumber],
            controller: _phone,
            keyboardType: TextInputType.phone,
            textDirection: TextDirection.ltr,
            decoration: deco(t.cmpPhone).copyWith(prefixText: '+966 '),
          ),
          SizedBox(height: context.rs(12)),
          TextField(
            autofillHints: const [AutofillHints.email],
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            textDirection: TextDirection.ltr,
            decoration: deco(t.cmpEmail),
          ),
          SizedBox(height: context.rs(12)),
          TextField(controller: _subject, decoration: deco(t.cmpSubject)),
        ],
        SizedBox(height: context.rs(14)),

        // ── Consent gate ──
        InkWell(
          borderRadius: Corners.control,
          onTap: busy
              ? null
              : () => setState(() {
                  _consent = !_consent;
                  _consentError = false;
                }),
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: context.rs(6)),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                BoardCheckbox(
                  value: _consent,
                  onChanged: busy
                      ? null
                      : (v) => setState(() {
                          _consent = v ?? false;
                          _consentError = false;
                        }),
                ),
                Expanded(
                  child: Text(
                    t.cmpConsent,
                    style: TextStyle(
                      fontSize: context.rf(11.5),
                      height: 1.5,
                      color: scheme.onSurface.withValues(alpha: 0.75),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_consentError && !_consent)
          Semantics(
            liveRegion: true,
            child: Row(
              children: [
                Icon(
                  Icons.error_outline_rounded,
                  size: IconSizes.s,
                  color: scheme.error,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    t.cpcAgreeFirst,
                    style: TextStyle(
                      color: scheme.error,
                      fontSize: context.rf(TypeScale.small),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        SizedBox(height: context.rs(10)),
        if (_fieldError || _phase == _Phase.failed)
          Padding(
            padding: EdgeInsets.only(bottom: context.rs(10)),
            child: Text(
              _fieldError ? t.formCheckFields : t.offersSubmitFailed,
              textAlign: TextAlign.center,
              style: TextStyle(color: scheme.error, fontSize: context.rf(TypeScale.small)),
            ),
          ),
      ],
    ).animate().fadeIn(duration: 240.ms).slideY(begin: 0.02, duration: 240.ms);
  }
}
