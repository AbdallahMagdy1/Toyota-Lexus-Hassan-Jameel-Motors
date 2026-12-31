import 'dart:convert' show base64Encode;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show FilteringTextInputFormatter;
import '../../../shared/layout/text_lines.dart' show EmailText;
import '../../../core/utils/bidi.dart' show formatSaudiPhone;
import '../../../shared/widgets/auth_text_field.dart' show authLineStrong;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/theme/theme_factory.dart' show destructiveInkOf, kAppFontFamily;
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/back_header.dart';
import '../../home/presentation/widgets/home_bits.dart' show softCardDecoration;
import '../../settings/bloc/locale_cubit.dart';
import '../bloc/profile_cubit.dart';
import 'sheets/contact_data_sheet.dart';
import 'sheets/delete_account_sheet.dart';
import 'sheets/my_data_sheet.dart' show showMyDataFullForm;
import 'sheets/password_sheet.dart';
import 'widgets/profile_bits.dart';
import '../../../core/design/tokens.dart';
import '../../../core/theme/app_palette.dart';

/// Splits a full name typed in one field into first / middle / last, the
/// shape the update-profile endpoint takes: first word, last word, and
/// everything between as the middle name.
({String first, String middle, String last}) splitFullName(String full) {
  final parts = full.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
  final list = parts.toList();
  if (list.isEmpty) return (first: '', middle: '', last: '');
  if (list.length == 1) return (first: list.first, middle: '', last: '');
  return (
    first: list.first,
    middle: list.sublist(1, list.length - 1).join(' '),
    last: list.last,
  );
}

/// Mockup ProfileEdit («بياناتي») as a page: avatar + «تغيير الصورة», the
/// name, mobile and email, the identity / password group, «حذف الحساب», and
/// a pinned «احفظ التغييرات».
void showMyDataPage(BuildContext context, ProfileCubit cubit) {
  cubit.ensureLookups();
  Navigator.of(context, rootNavigator: true).push<void>(
    MaterialPageRoute<void>(
      builder: (_) =>
          BlocProvider.value(value: cubit, child: const _MyDataPage()),
    ),
  );
}

final class _MyDataPage extends StatefulWidget {
  const _MyDataPage();

  @override
  State<_MyDataPage> createState() => _MyDataPageState();
}

final class _MyDataPageState extends State<_MyDataPage> {
  final _name = TextEditingController();
  late String _lang;
  String _original = '';
  String? _nameError;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _lang = context.read<LocaleCubit>().state.languageCode;
    final u = context.read<ProfileCubit>().state.user;
    if (u != null) {
      final parts = _lang == 'ar'
          ? [u.firstNameAr, u.middleNameAr, u.lastNameAr]
          : [u.firstNameEn, u.middleNameEn, u.lastNameEn];
      _original = parts
          .whereType<String>()
          .where((p) => p.trim().isNotEmpty)
          .join(' ');
      _name.text = _original;
    }
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  /// Only the name in the current language changes; every other field the
  /// endpoint takes is sent back exactly as loaded, so the payload shape is
  /// the same as the full form's.
  Future<void> _save() async {
    final t = AppLocalizations.of(context);
    final cubit = context.read<ProfileCubit>();
    final u = cubit.state.user;
    final guid = u?.guid;
    if (u == null || guid == null) return;
    final typed = _name.text.trim();
    if (typed == _original.trim()) {
      Navigator.of(context).pop();
      return;
    }
    final n = splitFullName(typed);
    if (n.first.isEmpty || n.last.isEmpty) {
      setState(() => _nameError = t.pfFullNameRequired);
      return;
    }
    setState(() {
      _nameError = null;
      _busy = true;
    });
    final messenger = ScaffoldMessenger.of(context);
    final ar = _lang == 'ar';
    final res = await cubit.repo.updateProfile(
      guid: guid,
      firstNameAr: ar ? n.first : (u.firstNameAr ?? ''),
      middleNameAr: ar ? n.middle : (u.middleNameAr ?? ''),
      lastNameAr: ar ? n.last : (u.lastNameAr ?? ''),
      firstNameEn: ar ? (u.firstNameEn ?? '') : n.first,
      middleNameEn: ar ? (u.middleNameEn ?? '') : n.middle,
      lastNameEn: ar ? (u.lastNameEn ?? '') : n.last,
      genderId: u.genderId,
      countryId: u.countryId,
      cityId: u.cityId,
      address: u.address ?? '',
    );
    if (!mounted) return;
    if (!res.ok) {
      setState(() => _busy = false);
      messenger.showSnackBar(SnackBar(content: Text(t.pfSaveFailed)));
      return;
    }
    await cubit.refreshUser();
    if (!mounted) return;
    messenger.showSnackBar(SnackBar(content: Text(t.pfSaved)));
    Navigator.of(context).pop();
  }

  Future<void> _pickPhoto() async {
    final t = AppLocalizations.of(context);
    final cubit = context.read<ProfileCubit>();
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 720,
      maxHeight: 720,
      imageQuality: 82,
    );
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    if (bytes.lengthInBytes > 4 * 1024 * 1024) return;
    final ok = await cubit.changeImage(base64Encode(bytes));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(ok ? t.pfPhotoUpdated : t.pfPhotoFailed)),
      );
  }

  Future<void> _delete() async {
    final t = AppLocalizations.of(context);
    final cubit = context.read<ProfileCubit>();
    final sure = await showBoardConfirm(
      context,
      icon: Icons.warning_amber_rounded,
      title: t.pfDeleteDialogTitle,
      body: t.pfDeleteDialogBody,
      cancel: t.pfCancel,
      confirm: t.pfDeleteAccount,
      destructive: true,
    );
    if (!mounted || !sure) return;
    showDeleteAccountSheet(context, cubit);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final state = context.watch<ProfileCubit>().state;
    final u = state.user;
    final cubit = context.read<ProfileCubit>();
    final initial = _name.text.trim().isEmpty
        ? '؟'
        : _name.text.trim().characters.first;
    final identity = (u?.identity ?? '').trim();
    final maskedId = identity.length > 4
        ? '${identity.substring(0, 1)}••••••${identity.substring(identity.length - 2)}'
        : identity;

    Widget label(String text) => Padding(
      padding: const EdgeInsetsDirectional.only(start: 4, bottom: 6),
      child: Text(
        text,
        // Board `.field label`: 13px bold on a 25px line.
        style: TextStyle(
          fontSize: TypeScale.label,
          height: 1.9,
          fontWeight: FontWeight.w700,
          color: scheme.onSurfaceVariant,
        ),
      ),
    );

    Widget readOnly(String text, VoidCallback onTap, {bool email = false}) =>
        Semantics(
      button: true,
      child: InkWell(
        borderRadius: Corners.control,
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 52),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          alignment: AlignmentDirectional.centerStart,
          decoration: BoxDecoration(
            color: scheme.surface,
            borderRadius: Corners.control,
            // Board `.input`: the 1px --line-strong outline.
            border: Border.all(color: authLineStrong(context)),
          ),
          child: email
              ? EmailText(text, style: const TextStyle(fontSize: TypeScale.title))
              : Text(
                  text,
                  textDirection: TextDirection.ltr,
                  style: const TextStyle(fontSize: TypeScale.title),
                ),
        ),
      ),
    );

    Widget row({
      required String title,
      String? caption,
      String? end,
      Color? color,
      VoidCallback? onTap,
      double minHeight = 52,
    }) => InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: minHeight),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: TypeScale.bodyLarge,
                        fontWeight: caption == null
                            ? FontWeight.w400
                            : FontWeight.w700,
                        color: color,
                      ),
                    ),
                    if (caption != null)
                      Text(
                        caption,
                        style: TextStyle(
                          fontSize: TypeScale.small,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
              if (end != null)
                Text(
                  end,
                  textDirection: TextDirection.ltr,
                  style: TextStyle(
                    fontSize: TypeScale.label,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              if (onTap != null)
                Icon(
                  Icons.chevron_right_rounded,
                  color: scheme.onSurfaceVariant,
                ),
            ],
          ),
        ),
      ),
    );

    Widget group(List<Widget> rows) => Container(
      clipBehavior: Clip.antiAlias,
      decoration: softCardDecoration(context, radius: 20),
      child: Column(
        children: [
          for (final (i, r) in rows.indexed) ...[
            if (i > 0) const Divider(height: 0, thickness: 1, indent: 16),
            r,
          ],
        ],
      ),
    );

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            BackHeader(title: t.pfMyData),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                children: [
                  Center(
                    child: Column(
                      children: [
                        Container(
                          width: 80,
                          height: 80,
                          alignment: Alignment.center,
                          clipBehavior: Clip.antiAlias,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: scheme.surfaceContainerHighest,
                            image: state.avatar == null
                                ? null
                                : DecorationImage(
                                    image: MemoryImage(state.avatar!),
                                    fit: BoxFit.cover,
                                  ),
                          ),
                          child: state.avatar == null
                              ? Text(
                                  initial,
                                  style: const TextStyle(
                                    fontSize: 30,
                                    fontWeight: FontWeight.w700,
                                  ),
                                )
                              : null,
                        ),
                        TextButton(
                          style: TextButton.styleFrom(
                            minimumSize: const Size(44, 44),
                            foregroundColor: AppPalette.of(context).link,
                            textStyle: const TextStyle(
                              fontFamily: kAppFontFamily,
                              fontSize: TypeScale.body,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          onPressed: state.avatarBusy ? null : _pickPhoto,
                          child: Text(t.pfChangePhoto),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  label(t.pfNameLabel),
                  ProfileNameField(controller: _name, error: _nameError),
                  const SizedBox(height: 12),
                  label(t.pfMobileShort),
                  // ProfileEdit board: «+966 55 123 4567».
                  readOnly(
                    formatSaudiPhone(u?.phone),
                    () => showContactDataSheet(context, cubit),
                  ),
                  const SizedBox(height: 12),
                  label(t.pfEmail),
                  readOnly(
                    u?.email ?? '',
                    () => showContactDataSheet(context, cubit),
                    email: true,
                  ),
                  const SizedBox(height: 12),
                  group([
                    if (identity.isNotEmpty)
                      row(
                        title: t.pfIdentity,
                        caption: t.pfAbsherVerified,
                        end: maskedId,
                        minHeight: 60,
                      ),
                    row(
                      title: t.pfPassword,
                      onTap: () => showPasswordSheet(context, cubit),
                      minHeight: 64,
                    ),
                  ]),
                  const SizedBox(height: 12),
                  group([
                    row(
                      title: t.pfDeleteAccount,
                      // Mockup: the brand ink (Toyota red, Lexus ink); in
                      // dark the error-on-surface token (≥ 4.5:1).
                      color: destructiveInkOf(scheme),
                      onTap: _delete,
                    ),
                  ]),
                  // The website's full profile form (gender, city, account
                  // type, CR…) stays one tap away.
                  const SizedBox(height: 12),
                  group([
                    row(
                      title: t.pfAllDetails,
                      onTap: () => showMyDataFullForm(context, cubit),
                    ),
                  ]),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              child: ProfileSaveButton(
                label: t.pfSaveChanges,
                busy: _busy,
                onPressed: _save,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The ProfileEdit name field. A long name wraps onto more lines (2× text
/// on 320 cut it mid-word, «ل تجريبي…», in a one-line field); Return still
/// ends the edit — the name never takes a line break.
final class ProfileNameField extends StatelessWidget {
  const ProfileNameField({super.key, required this.controller, this.error});

  final TextEditingController controller;
  final String? error;

  @override
  Widget build(BuildContext context) => TextField(
    key: const ValueKey('profile-name-field'),
    controller: controller,
    autofillHints: const [AutofillHints.name],
    keyboardType: TextInputType.name,
    minLines: 1,
    maxLines: null,
    inputFormatters: [FilteringTextInputFormatter.deny(RegExp('[\n\r]'))],
    textInputAction: TextInputAction.done,
    decoration: InputDecoration(
      errorText: error,
      constraints: const BoxConstraints(minHeight: 52),
    ),
  );
}
