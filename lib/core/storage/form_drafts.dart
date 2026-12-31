import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Where drafts live. The default is the platform keychain / encrypted
/// prefs (drafts hold ID numbers and salaries); tests use [MemoryDraftBackend].
abstract interface class DraftBackend {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

final class SecureDraftBackend implements DraftBackend {
  const SecureDraftBackend();

  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock_this_device,
    ),
  );

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}

final class MemoryDraftBackend implements DraftBackend {
  final Map<String, String> data = {};

  @override
  Future<String?> read(String key) async => data[key];

  @override
  Future<void> write(String key, String value) async => data[key] = value;

  @override
  Future<void> delete(String key) async => data.remove(key);
}

/// A saved, unsent long form (backlog r31 #34): its text fields by name.
final class FormDraft {
  const FormDraft(this.fields, this.savedAt);

  final Map<String, String> fields;
  final DateTime savedAt;

  bool get isEmpty => fields.values.every((v) => v.trim().isEmpty);
}

/// Local drafts of the long forms (finance application, sell-car wizard,
/// complaint, quote request), one per form per signed-in user, kept on
/// this device only and encrypted. Cleared on a successful submit; older
/// than [maxAge] → dropped.
final class FormDrafts {
  FormDrafts(this._backend);

  static FormDrafts instance = FormDrafts(const SecureDraftBackend());

  final DraftBackend _backend;

  static const maxAge = Duration(days: 30);

  /// Forms whose draft was just cleared (submit): a closing form must not
  /// write it back on its way out.
  final Set<String> _cleared = {};

  static String keyOf(String form, String user) => 'hj_draft:$user:$form';

  Future<FormDraft?> load(String form, {required String user}) async {
    final key = keyOf(form, user);
    _cleared.remove(key);
    try {
      final raw = await _backend.read(key);
      if (raw == null) return null;
      final j = jsonDecode(raw) as Map<String, dynamic>;
      final at = DateTime.tryParse('${j['at']}');
      if (at == null || DateTime.now().difference(at) > maxAge) {
        await _backend.delete(key);
        return null;
      }
      final fields = <String, String>{
        for (final e in (j['f'] as Map<String, dynamic>? ?? {}).entries)
          if (e.value is String) e.key: e.value as String,
      };
      final d = FormDraft(fields, at);
      return d.isEmpty ? null : d;
    } catch (_) {
      return null;
    }
  }

  Future<void> save(
    String form,
    Map<String, String> fields, {
    required String user,
  }) async {
    final key = keyOf(form, user);
    if (_cleared.contains(key)) return;
    final kept = {
      for (final e in fields.entries)
        if (e.value.trim().isNotEmpty) e.key: e.value,
    };
    try {
      if (kept.isEmpty) {
        await _backend.delete(key);
      } else {
        await _backend.write(
          key,
          jsonEncode({'at': DateTime.now().toIso8601String(), 'f': kept}),
        );
      }
    } catch (_) {
      // Keychain unavailable: the form simply has no draft.
    }
  }

  /// The form was sent: forget its draft.
  Future<void> clear(String form, {required String user}) async {
    final key = keyOf(form, user);
    _cleared.add(key);
    try {
      await _backend.delete(key);
    } catch (_) {}
  }

  @visibleForTesting
  static void useMemory() => instance = FormDrafts(MemoryDraftBackend());
}
